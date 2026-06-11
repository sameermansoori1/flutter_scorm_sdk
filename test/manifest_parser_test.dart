import 'package:flutter_scorm_sdk/flutter_scorm_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

const _scorm12Manifest = '''
<?xml version="1.0" standalone="no"?>
<manifest identifier="com.example.golf" version="1.2"
  xmlns="http://www.imsproject.org/xsd/imscp_rootv1p1p2"
  xmlns:adlcp="http://www.adlnet.org/xsd/adlcp_rootv1p2">
  <metadata>
    <schema>ADL SCORM</schema>
    <schemaversion>1.2</schemaversion>
  </metadata>
  <organizations default="ORG-1">
    <organization identifier="ORG-1">
      <title>Golf Explained</title>
      <item identifier="ITEM-1" identifierref="RES-1">
        <title>Playing</title>
      </item>
    </organization>
  </organizations>
  <resources>
    <resource identifier="RES-1" type="webcontent" adlcp:scormtype="sco" href="shared/launchpage.html">
      <file href="shared/launchpage.html"/>
    </resource>
  </resources>
</manifest>
''';

const _scorm2004Manifest = '''
<?xml version="1.0"?>
<manifest identifier="course-2004"
  xmlns:adlcp="http://www.adlnet.org/xsd/adlcp_v1p3">
  <metadata>
    <schema>ADL SCORM</schema>
    <schemaversion>2004 4th Edition</schemaversion>
  </metadata>
  <organizations default="O">
    <organization identifier="O">
      <title>Modern Course</title>
      <item identifier="I" identifierref="R"><title>Mod</title></item>
    </organization>
  </organizations>
  <resources>
    <resource identifier="R" type="webcontent" href="index.html"/>
  </resources>
</manifest>
''';

void main() {
  const parser = ManifestParser();

  test('parses SCORM 1.2 manifest', () {
    final manifest = parser.parse(_scorm12Manifest, contentRoot: '/tmp/pkg');
    expect(manifest.version, ScormVersion.scorm12);
    expect(manifest.title, 'Golf Explained');
    expect(manifest.identifier, 'com.example.golf');
    expect(manifest.launchUrl, 'shared/launchpage.html');
    expect(manifest.contentRoot, '/tmp/pkg');
  });

  test('detects SCORM 2004 version', () {
    final manifest = parser.parse(_scorm2004Manifest, contentRoot: '/tmp/pkg');
    expect(manifest.version, ScormVersion.scorm2004);
    expect(manifest.launchUrl, 'index.html');
  });

  test('throws on invalid XML', () {
    expect(
      () => parser.parse('not xml <<<', contentRoot: '/tmp'),
      throwsA(isA<ScormException>()),
    );
  });
}
