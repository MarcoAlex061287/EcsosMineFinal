import 'package:flutter/material.dart';

class RoleSelection extends StatefulWidget {
  final String currentRole;
  final Function(String) onRoleSelected;

  const RoleSelection({
    super.key,
    required this.onRoleSelected,
    this.currentRole = 'Jefe de Minas',
  });

  @override
  State<RoleSelection> createState() => _RoleSelectionState();
}

class _RoleSelectionState extends State<RoleSelection> {
  late String _selectedRole;

  final List<Map<String, dynamic>> roles = [
    {
      'title': 'Jefe de Minas',
      'icon': Icons.engineering,
      'color': Colors.amber,
      'desc': 'Operaciones subterráneas y rajo abierto'
    },
    {
      'title': 'Supervisor HSEQ',
      'icon': Icons.health_and_safety,
      'color': Colors.greenAccent,
      'desc': 'Seguridad, salud y medio ambiente'
    },
    {
      'title': 'Geólogo de Mina',
      'icon': Icons.terrain,
      'color': Colors.orangeAccent,
      'desc': 'Control de leyes y exploración'
    },
    {
      'title': 'Ingeniero de Planta',
      'icon': Icons.factory,
      'color': Colors.cyanAccent,
      'desc': 'Procesamiento y conminución'
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedRole = widget.currentRole;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: const Color(0xFF1E2638),
      child: Container(
        padding: const EdgeInsets.all(20),
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.badge, size: 40, color: Colors.cyanAccent),
            const SizedBox(height: 10),
            const Text(
              "SELECCIONAR ROL",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              "Elige el perfil técnico para el Simulacro de Crisis",
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 15),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: roles.map((r) {
                    final bool isSelected = _selectedRole == r['title'];
                    final Color roleColor = r['color'] as Color;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? roleColor.withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.05),
                        border: Border.all(
                          color: isSelected ? roleColor : Colors.white24,
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: roleColor.withValues(alpha: 0.2),
                          child: Icon(r['icon'] as IconData, color: roleColor),
                        ),
                        title: Text(
                          r['title'] as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          r['desc'] as String,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 11,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check_circle, color: roleColor)
                            : const Icon(Icons.chevron_right, color: Colors.white30),
                        onTap: () {
                          setState(() {
                            _selectedRole = r['title'] as String;
                          });
                          widget.onRoleSelected(_selectedRole);
                          Navigator.pop(context, _selectedRole);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}