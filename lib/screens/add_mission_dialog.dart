import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/mission_provider.dart';

class AddMissionDialog extends ConsumerStatefulWidget {
  final Mission? missionToEdit;
  const AddMissionDialog({super.key, this.missionToEdit});

  @override
  ConsumerState<AddMissionDialog> createState() => _AddMissionDialogState();
}

class _AddMissionDialogState extends ConsumerState<AddMissionDialog> {
  final _titleController = TextEditingController();
  MissionType _selectedType = MissionType.Main;

  @override
  void initState() {
    super.initState();
    if (widget.missionToEdit != null) {
      _titleController.text = widget.missionToEdit!.title;
      _selectedType = widget.missionToEdit!.type;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.missionToEdit != null ? 'Editar Missão' : 'Nova Missão',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Título da Missão',
              hintText: 'Ex: Fazer exercícios',
            ),
            autofocus: true,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<MissionType>(
            value: _selectedType,
            decoration: const InputDecoration(labelText: 'Tipo de Missão'),
            items: MissionType.values.map((type) {
              return DropdownMenuItem(
                value: type,
                child: Text(type.name.toUpperCase()),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedType = value;
                });
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_titleController.text.isNotEmpty) {
              if (widget.missionToEdit != null) {
                // EDIT
                final updatedMission = widget.missionToEdit!
                  ..title = _titleController.text
                  ..type = _selectedType;

                ref
                    .read(missionControllerProvider.notifier)
                    .editMission(updatedMission);
              } else {
                // ADD
                ref
                    .read(missionControllerProvider.notifier)
                    .addMission(_titleController.text, _selectedType);
              }
              Navigator.pop(context);
            }
          },
          child: Text(widget.missionToEdit != null ? 'Salvar' : 'Adicionar'),
        ),
      ],
    );
  }
}
