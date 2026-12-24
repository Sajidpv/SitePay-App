/// URLs inside the estimates feature (the shared `Routes.newEstimate` opens the
/// flow; these open the editor directly, which the flow itself needs).
String estimateEditorPath(String siteId) => Uri(path: '/estimates/new', queryParameters: {'siteId': siteId, 'editor': '1'}).toString();

String estimateEditPath(String id) => '/estimates/${Uri.encodeComponent(id)}/edit';
