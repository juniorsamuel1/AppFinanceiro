import 'package:finance_app/core/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Layout principal com Sidebar + Navbar (estilo Vuexy)
class MainLayoutScreen extends ConsumerStatefulWidget {
  final Widget child;
  const MainLayoutScreen({super.key, required this.child});

  @override
  ConsumerState<MainLayoutScreen> createState() => _MainLayoutScreenState();
}

class _MainLayoutScreenState extends ConsumerState<MainLayoutScreen> {
  // Controla se o menu está expandido ou colapsado
  bool _isMenuExpanded = true;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(supabaseProvider).auth.currentUser;
    final isSmallScreen = MediaQuery.of(context).size.width < 1200;

    return Scaffold(
      body: Row(
        children: [
          // --- SIDEBAR ---
          if (!isSmallScreen)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: _isMenuExpanded ? 260 : 80,
              child: _Sidebar(
                isExpanded: _isMenuExpanded,
                onToggle: () {
                  setState(() {
                    _isMenuExpanded = !_isMenuExpanded;
                  });
                },
              ),
            ),

          // --- MAIN CONTENT ---
          Expanded(
            child: Column(
              children: [
                // --- NAVBAR ---
                _Navbar(
                  userName: user?.email ?? 'Usuário',
                  onMenuTap: isSmallScreen
                      ? () {
                          // Abre drawer no mobile
                          Scaffold.of(context).openDrawer();
                        }
                      : null,
                ),

                // --- CONTENT ---
                Expanded(
                  child: Container(
                    color: const Color(0xFFF4F7FA),
                    child: widget.child,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      // Drawer para telas pequenas
      drawer: isSmallScreen
          ? Drawer(
              child: _Sidebar(
                isExpanded: true,
                onToggle: () {
                  Navigator.of(context).pop();
                },
              ),
            )
          : null,
    );
  }
}

/// Widget do Sidebar (Menu Lateral)
class _Sidebar extends ConsumerWidget {
  final bool isExpanded;
  final VoidCallback onToggle;

  const _Sidebar({
    required this.isExpanded,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // --- LOGO + TOGGLE ---
          Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  Icons.savings_outlined,
                  color: Theme.of(context).colorScheme.primary,
                  size: 32,
                ),
                if (isExpanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Financeiro',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
                IconButton(
                  icon: Icon(
                    isExpanded ? Icons.chevron_left : Icons.chevron_right,
                    color: Colors.grey.shade600,
                  ),
                  onPressed: onToggle,
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // --- MENU ITEMS ---
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _MenuItem(
                  icon: Icons.dashboard_outlined,
                  label: 'Dashboard',
                  isExpanded: isExpanded,
                  isActive: true,
                  onTap: () {
                    context.go('/home');
                  },
                ),
                _MenuItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'Contas',
                  isExpanded: isExpanded,
                  onTap: () {
                    context.go('/home');
                  },
                ),
                _MenuItem(
                  icon: Icons.swap_horiz_outlined,
                  label: 'Transações',
                  isExpanded: isExpanded,
                  onTap: () {
                    // TODO: Implementar rota
                  },
                ),
                _MenuItem(
                  icon: Icons.category_outlined,
                  label: 'Categorias',
                  isExpanded: isExpanded,
                  onTap: () {
                    // TODO: Implementar rota
                  },
                ),
                _MenuItem(
                  icon: Icons.analytics_outlined,
                  label: 'Relatórios',
                  isExpanded: isExpanded,
                  onTap: () {
                    // TODO: Implementar rota
                  },
                ),
                
                const SizedBox(height: 16),
                if (isExpanded)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      'CONFIGURAÇÕES',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.grey.shade500,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                const SizedBox(height: 8),
                
                _MenuItem(
                  icon: Icons.settings_outlined,
                  label: 'Configurações',
                  isExpanded: isExpanded,
                  onTap: () {
                    // TODO: Implementar rota
                  },
                ),
              ],
            ),
          ),

          // --- LOGOUT ---
          const Divider(height: 1),
          _MenuItem(
            icon: Icons.logout,
            label: 'Sair',
            isExpanded: isExpanded,
            isLogout: true,
            onTap: () async {
              await ref.read(supabaseProvider).auth.signOut();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Widget de Item do Menu
class _MenuItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isExpanded;
  final bool isActive;
  final bool isLogout;
  final VoidCallback onTap;

  const _MenuItem({
    required this.icon,
    required this.label,
    required this.isExpanded,
    this.isActive = false,
    this.isLogout = false,
    required this.onTap,
  });

  @override
  State<_MenuItem> createState() => _MenuItemState();
}

class _MenuItemState extends State<_MenuItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final isActive = widget.isActive;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        decoration: BoxDecoration(
          color: isActive
              ? primaryColor.withOpacity(0.08)
              : _isHovered
                  ? Colors.grey.shade100
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  widget.icon,
                  size: 22,
                  color: widget.isLogout
                      ? Colors.red.shade700
                      : isActive
                          ? primaryColor
                          : Colors.grey.shade700,
                ),
                if (widget.isExpanded) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                        color: widget.isLogout
                            ? Colors.red.shade700
                            : isActive
                                ? primaryColor
                                : Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Widget da Navbar (Barra Superior)
class _Navbar extends StatelessWidget {
  final String userName;
  final VoidCallback? onMenuTap;

  const _Navbar({
    required this.userName,
    this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            // --- MENU TOGGLE (Mobile) ---
            if (onMenuTap != null)
              IconButton(
                icon: const Icon(Icons.menu),
                onPressed: onMenuTap,
              ),

            const Spacer(),

            // --- SEARCH ---
            Container(
              width: 300,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Buscar...',
                  prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),

            const SizedBox(width: 16),

            // --- NOTIFICATIONS ---
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {
                    // TODO: Abrir notificações
                  },
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(width: 8),

            // --- USER MENU ---
            PopupMenuButton<String>(
              offset: const Offset(0, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    child: Text(
                      userName[0].toUpperCase(),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName.split('@')[0],
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Usuário',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.keyboard_arrow_down, color: Colors.grey.shade600),
                ],
              ),
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'profile',
                  child: Row(
                    children: [
                      Icon(Icons.person_outline),
                      SizedBox(width: 12),
                      Text('Meu Perfil'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'settings',
                  child: Row(
                    children: [
                      Icon(Icons.settings_outlined),
                      SizedBox(width: 12),
                      Text('Configurações'),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Colors.red),
                      SizedBox(width: 12),
                      Text('Sair', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}