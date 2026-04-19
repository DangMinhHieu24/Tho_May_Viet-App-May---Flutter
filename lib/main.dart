import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:core/core.dart';
import 'package:home/home.dart';
import 'package:home/di/injection.dart' as home_di;
import 'package:home/presentation/bloc/home_bloc.dart';
import 'package:home/presentation/bloc/home_event.dart';
import 'package:home/presentation/widgets/alarm_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await initCore();
  
  // Initialize Home package
  await home_di.initHomePackage();
  
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lụa Đào',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      locale: const Locale('vi', 'VN'),
      supportedLocales: const [
        Locale('vi', 'VN'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routes: {
        '/alarm': (context) => const AlarmScreen(),
      },
      home: BlocProvider(
        create: (context) => home_di.sl<HomeBloc>()..add(LoadRecentCustomers()),
        child: const HomePage(),
      ),
    );
  }
}
