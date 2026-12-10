import 'package:material_ui/material_ui.dart';

class EvidenceViewer extends StatelessWidget {
  const EvidenceViewer({super.key, required this.image, this.title = 'Bukti foto'});

  final ImageProvider image;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 5,
          child: Image(image: image, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
