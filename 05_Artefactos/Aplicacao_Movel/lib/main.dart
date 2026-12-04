import 'package:ridesync/services/sessao_store.dart';
import 'package:flutter/material.dart';
import 'app.dart';
Future <void> main() async {

  WidgetsFlutterBinding.ensureInitialized();

  try{
    await SessaoStore.restaurar();
  } catch (_) {
    debugPrint('Não foi possivel recuperar a sessão guardada.');

  }
  runApp(const RideSyncApp());
}

