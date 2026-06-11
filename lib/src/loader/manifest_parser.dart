import 'package:xml/xml.dart';

import '../runtime/scorm_error.dart';
import '../runtime/scorm_version.dart';
import 'course_manifest.dart';

/// Parses an `imsmanifest.xml` document into a [CourseManifest].
///
/// The parser is namespace-tolerant (it matches on local element names) so it
/// works across SCORM Cloud, Moodle, Rustici, Storyline, Captivate, iSpring and
/// Rise exports which all use slightly different prefixes.
class ManifestParser {
  const ManifestParser();

  /// Parses [xmlContent] and resolves paths relative to [contentRoot].
  CourseManifest parse(String xmlContent, {required String contentRoot}) {
    final XmlDocument document;
    try {
      document = XmlDocument.parse(xmlContent);
    } catch (e) {
      throw ScormException('imsmanifest.xml is not valid XML', cause: e);
    }

    final manifest = _firstByLocal(document.rootElement, 'manifest') ??
        document.rootElement;

    final version = _detectVersion(manifest);
    final identifier =
        manifest.getAttribute('identifier')?.trim() ?? 'scorm-package';
    final launchUrl = _detectLaunchUrl(manifest);
    final title = _detectTitle(manifest) ?? identifier;

    if (launchUrl == null || launchUrl.isEmpty) {
      throw const ScormException(
        'Could not determine the launch file from imsmanifest.xml',
      );
    }

    return CourseManifest(
      version: version,
      launchUrl: launchUrl,
      title: title,
      identifier: identifier,
      contentRoot: contentRoot,
    );
  }

  ScormVersion _detectVersion(XmlElement manifest) {
    // Primary signal: <schemaversion> inside <metadata>.
    final schemaVersion =
        _firstByLocal(manifest, 'schemaversion')?.innerText.trim() ?? '';
    final lower = schemaVersion.toLowerCase();
    if (lower.contains('1.2')) return ScormVersion.scorm12;
    if (lower.contains('2004') ||
        lower.contains('cam 1.3') ||
        lower.contains('1.3')) {
      return ScormVersion.scorm2004;
    }

    // Secondary signal: namespace declarations.
    final declared = manifest.attributes
        .map((a) => a.value.toLowerCase())
        .join(' ');
    if (declared.contains('adlcp_rootv1p2') ||
        declared.contains('imscp_rootv1p1p2')) {
      return ScormVersion.scorm12;
    }
    if (declared.contains('adlcp_v1p3') ||
        declared.contains('adlseq_v1p3') ||
        declared.contains('imscp_v1p1')) {
      return ScormVersion.scorm2004;
    }

    // Default to 1.2 which is by far the most common in the wild.
    return ScormVersion.scorm12;
  }

  String? _detectTitle(XmlElement manifest) {
    final organizations = _firstByLocal(manifest, 'organizations');
    if (organizations != null) {
      final org = _defaultOrganization(organizations);
      final title = org == null ? null : _firstByLocal(org, 'title')?.innerText;
      if (title != null && title.trim().isNotEmpty) return title.trim();
    }
    return null;
  }

  String? _detectLaunchUrl(XmlElement manifest) {
    final resources = _firstByLocal(manifest, 'resources');
    if (resources == null) return null;

    final resourcesBase = resources.getAttribute('base') ??
        resources.getAttributeNode('base', namespace: '*')?.value ??
        '';

    // Preferred path: default organization -> first item with identifierref.
    final organizations = _firstByLocal(manifest, 'organizations');
    if (organizations != null) {
      final org = _defaultOrganization(organizations);
      if (org != null) {
        for (final item in _descendantsByLocal(org, 'item')) {
          final ref = item.getAttribute('identifierref');
          if (ref != null && ref.isNotEmpty) {
            final href = _hrefForResource(resources, ref, resourcesBase);
            if (href != null) return href;
          }
        }
      }
    }

    // Fallback: first resource with an href (prefer a SCO).
    final allResources = _childrenByLocal(resources, 'resource');
    XmlElement? candidate;
    for (final resource in allResources) {
      if (resource.getAttribute('href') == null) continue;
      final scormType = resource.attributes
          .firstWhere(
            (a) => a.name.local == 'scormType' || a.name.local == 'scormtype',
            orElse: () => XmlAttribute(XmlName('x'), ''),
          )
          .value
          .toLowerCase();
      if (scormType == 'sco') {
        candidate = resource;
        break;
      }
      candidate ??= resource;
    }
    if (candidate != null) {
      return _join(resourcesBase, candidate.getAttribute('href')!);
    }
    return null;
  }

  String? _hrefForResource(
    XmlElement resources,
    String identifier,
    String resourcesBase,
  ) {
    for (final resource in _childrenByLocal(resources, 'resource')) {
      if (resource.getAttribute('identifier') == identifier) {
        final href = resource.getAttribute('href');
        if (href == null || href.isEmpty) return null;
        final resourceBase = resource.getAttribute('base') ?? '';
        return _join(_join(resourcesBase, resourceBase), href);
      }
    }
    return null;
  }

  XmlElement? _defaultOrganization(XmlElement organizations) {
    final defaultId = organizations.getAttribute('default');
    final orgs = _childrenByLocal(organizations, 'organization');
    if (orgs.isEmpty) return null;
    if (defaultId != null) {
      for (final org in orgs) {
        if (org.getAttribute('identifier') == defaultId) return org;
      }
    }
    return orgs.first;
  }

  String _join(String base, String href) {
    if (base.isEmpty) return _normalize(href);
    final b = base.endsWith('/') ? base : '$base/';
    final h = href.startsWith('/') ? href.substring(1) : href;
    return _normalize('$b$h');
  }

  String _normalize(String path) {
    var p = path.trim().replaceAll('\\', '/');
    // Strip any query/fragment for the file lookup; the player keeps them.
    if (p.startsWith('./')) p = p.substring(2);
    return p;
  }

  XmlElement? _firstByLocal(XmlElement element, String local) {
    if (element.name.local == local) return element;
    for (final e in element.descendantElements) {
      if (e.name.local == local) return e;
    }
    return null;
  }

  List<XmlElement> _childrenByLocal(XmlElement element, String local) =>
      element.childElements.where((e) => e.name.local == local).toList();

  List<XmlElement> _descendantsByLocal(XmlElement element, String local) =>
      element.descendantElements.where((e) => e.name.local == local).toList();
}
