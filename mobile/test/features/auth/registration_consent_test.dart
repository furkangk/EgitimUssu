import 'package:egitim_ussu_mobile/features/auth/domain/entities/user_session.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_state.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/register_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';

class ConsentAuth extends FakeAuthRepository {
  String? version;
  bool teacher = true, parent = true;
  @override
  Future<UserSession> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? phoneNumber,
    int roleId = 2,
    String? noticeVersion,
    bool shareWithTeacher = false,
    bool shareWithParent = false,
  }) async {
    version = noticeVersion;
    teacher = shareWithTeacher;
    parent = shareWithParent;
    return FakeAuthRepository.defaultSession();
  }
}

void main() {
  test('registration remains authenticated when selected sharing setup fails',()async{
    final r=ConsentAuth();final c=AuthCubit(r);await c.register(email:'a@b.com',password:'Passw0rd!',firstName:'A',lastName:'B',noticeVersion:'v0-taslak',shareWithTeacher:true);
    expect(c.state.status,AuthStatus.authenticated);expect(c.state.registrationSharingFailed,true);expect(r.teacher,true);await c.close();
  });
  for(final locale in ['tr','en']){
    testWidgets('optional sharing starts off and signup remains enabled $locale',(tester)async{
      final r=ConsentAuth();final c=AuthCubit(r);addTearDown(c.close);
      await tester.pumpWidget(BlocProvider.value(value:c,child:MaterialApp(locale:Locale(locale),localizationsDelegates:AppLocalizations.localizationsDelegates,supportedLocales:AppLocalizations.supportedLocales,home:const RegisterPage(role:'ogrenci'))));await tester.pumpAndSettle();
      expect(tester.widgetList<CheckboxListTile>(find.byType(CheckboxListTile)).map((w)=>w.value),[false,false]);
      final fields=find.byType(TextFormField);await tester.enterText(fields.at(0),'Ada');await tester.enterText(fields.at(1),'Test');await tester.enterText(fields.at(3),'ada@test.com');await tester.enterText(fields.at(4),'Passw0rd!');
      final button=find.byType(FilledButton);await tester.ensureVisible(button);await tester.pumpAndSettle();await tester.tap(button);await tester.pumpAndSettle();
      expect(c.state.status,AuthStatus.authenticated);expect(r.version,'v0-taslak');expect(r.teacher,false);expect(r.parent,false);expect(tester.takeException(),isNull);
    });
  }

  test(
    'registration acknowledges notice and permits both optional grants off',
    () async {
      final r = ConsentAuth();
      final c = AuthCubit(r);
      await c.register(
        email: 'a@b.com',
        password: 'Passw0rd!',
        firstName: 'A',
        lastName: 'B',
        noticeVersion: 'v0-taslak',
      );
      expect(c.state.status, AuthStatus.authenticated);
      expect(r.version, 'v0-taslak');
      expect(r.teacher, false);
      expect(r.parent, false);
      await c.close();
    },
  );
}
