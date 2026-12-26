import 'dart:io';

Map<String, Map<int, Map<int, int>>> measureRecitations(String root) => {
  for (final folder in _folders(root))
    _name(folder): {
      for (final surah in _folders(folder.path))
        if (int.tryParse(_name(surah)) case final number?)
          number: {
            for (final file in surah.listSync().whereType<File>())
              if (int.tryParse(_name(file).split('.').first) case final ayah?)
                ayah: file.lengthSync(),
          },
    },
};

Iterable<Directory> _folders(String path) {
  final folder = Directory(path);
  return folder.existsSync()
      ? folder.listSync().whereType<Directory>()
      : const [];
}

String _name(FileSystemEntity entity) =>
    entity.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty);
