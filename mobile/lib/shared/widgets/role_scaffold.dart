import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Rol basligi (1D) + govde iskeleti. Giris/kayit disindaki tum ekranlar
/// `Scaffold(appBar: ...)` yerine bunu kullanir.
class RoleScaffold extends StatelessWidget {
  const RoleScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.actions = const [],
    this.semanticTitle,
    this.backgroundColor,
  });

  final Widget body;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final List<RoleHeaderAction> actions;
  final String? semanticTitle;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: backgroundColor ?? AppColors.background,
        bottomNavigationBar: bottomNavigationBar,
        floatingActionButton: floatingActionButton,
        body: Column(
          children: <Widget>[
            RoleHeader(actions: actions, semanticTitle: semanticTitle),
            // Ust sistem boslugunu baslik karsilar; govdedeki dolgusuz
            // ListView/GridView onu ikinci kez eklemesin.
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
