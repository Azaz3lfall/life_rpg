import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/player_provider.dart';

class AvatarSelectionDialog extends ConsumerStatefulWidget {
  final String currentName;
  final String? currentAvatar;
  final String? currentBackground;
  final String? currentAvatarColor;

  const AvatarSelectionDialog({
    super.key,
    required this.currentName,
    this.currentAvatar,
    this.currentBackground,
    this.currentAvatarColor,
  });

  @override
  ConsumerState<AvatarSelectionDialog> createState() =>
      _AvatarSelectionDialogState();
}

class _AvatarSelectionDialogState extends ConsumerState<AvatarSelectionDialog> {
  late String _tempName;
  String? _selectedAvatar;
  String? _selectedBackground;
  String? _selectedColor;

  final List<String> _avatars = [
    'assets/images/classes/BarbaroF.png',
    'assets/images/classes/BarbaroM.png',
    'assets/images/classes/BardoF.png',
    'assets/images/classes/BardoM.png',
    'assets/images/classes/DruidaF.png',
    'assets/images/classes/DruidaM.png',
    'assets/images/classes/LadinoF.png',
    'assets/images/classes/LadinoM.png',
    'assets/images/classes/MagoF.png',
    'assets/images/classes/MagoM.png',
    'assets/images/classes/ArqueiroF.png',
    'assets/images/classes/ArqueiroM.png',
    'assets/images/classes/cavaleiroF.png',
    'assets/images/classes/cavaleiroM.png',
  ];

  final List<String> _backgrounds = [
    'assets/images/cenarios/castelo.png',
    'assets/images/cenarios/floresta.png',
    'assets/images/cenarios/taverna.png',
    'assets/images/cenarios/caverna.png',
  ];

  // Cores sólidas para o fundo do avatar
  final List<String> _avatarColors = [
    '#F44336', // Red
    '#E91E63', // Pink
    '#9C27B0', // Purple
    '#673AB7', // Deep Purple
    '#3F51B5', // Indigo
    '#2196F3', // Blue
    '#03A9F4', // Light Blue
    '#00BCD4', // Cyan
    '#009688', // Teal
    '#4CAF50', // Green
    '#8BC34A', // Light Green
    '#CDDC39', // Lime
    '#FFEB3B', // Yellow
    '#FFC107', // Amber
    '#FF9800', // Orange
    '#FF5722', // Deep Orange
    '#795548', // Brown
    '#9E9E9E', // Grey
    '#607D8B', // Blue Grey
    '#000000', // Black
    '#FFFFFF', // White
  ];

  @override
  void initState() {
    super.initState();
    _tempName = widget.currentName;
    _selectedAvatar = widget.currentAvatar;
    _selectedBackground = widget.currentBackground;
    _selectedColor = widget.currentAvatarColor;
  }

  Color _hexToColor(String hex) {
    final buffer = StringBuffer();
    if (hex.length == 6 || hex.length == 7) buffer.write('ff');
    buffer.write(hex.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1E1E1E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Editar Perfil",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),

              // Nome
              TextField(
                onChanged: (val) => _tempName = val,
                controller: TextEditingController(text: _tempName),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "Nome do Herói",
                  labelStyle: const TextStyle(color: Colors.grey),
                  enabledBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Colors.grey),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: const BorderSide(color: Colors.purpleAccent),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Seleção de Avatar
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Escolha seu Avatar:",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 80,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _avatars.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 15),
                  itemBuilder: (context, index) {
                    final path = _avatars[index];
                    final isSelected = _selectedAvatar == path;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedAvatar = path),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isSelected
                                ? Colors.purpleAccent
                                : Colors.transparent,
                            width: 3,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: CircleAvatar(
                          radius: 30,
                          backgroundColor: _selectedColor != null
                              ? _hexToColor(_selectedColor!)
                              : Colors.grey[800],
                          backgroundImage: AssetImage(path),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              // Seleção de Cor de Fundo do Avatar
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Cor de Fundo do Avatar:",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 50,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _avatarColors.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final colorHex = _avatarColors[index];
                    final color = _hexToColor(colorHex);
                    final isSelected = _selectedColor == colorHex;

                    return GestureDetector(
                      onTap: () => setState(() => _selectedColor = colorHex),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(color: Colors.white, width: 3)
                              : null,
                        ),
                        child: isSelected
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 20,
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 20),

              // Seleção de Cenário
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Escolha o Cenário:",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 100, // Um pouco maior para ver o cenário
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _backgrounds.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 15),
                  itemBuilder: (context, index) {
                    final path = _backgrounds[index];
                    final isSelected = _selectedBackground == path;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedBackground = path),
                      child: Container(
                        width: 140,
                        decoration: BoxDecoration(
                          color: Colors.grey[800],
                          image: DecorationImage(
                            image: AssetImage(path),
                            fit: BoxFit.cover,
                            colorFilter: isSelected
                                ? null
                                : ColorFilter.mode(
                                    Colors.black.withOpacity(0.5),
                                    BlendMode.darken,
                                  ),
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? Colors.purpleAccent
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: isSelected
                            ? const Center(
                                child: Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 30),

              // Botão Salvar
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFBB86FC),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () async {
                      await ref
                          .read(playerControllerProvider.notifier)
                          .updateProfile(
                            name: _tempName,
                            avatarPath: _selectedAvatar,
                            avatarColor: _selectedColor,
                            backgroundPath: _selectedBackground,
                          );
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text(
                      "SALVAR",
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
