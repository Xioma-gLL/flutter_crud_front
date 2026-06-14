import 'dart:convert';

import 'package:crud_withnodejs/models/empleado.dart';
import 'package:crud_withnodejs/models/empresa.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const apiBase =
      'https://warm-mesa-10186-5fb03ad12651.herokuapp.com/api';
  static const empresasBase = '$apiBase/empresas';
  static const _tokenKey = 'jwt_token';

  static Future<void> register({
    required String nombre,
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$apiBase/auth/register'),
      headers: _jsonHeaders(),
      body: json.encode({
        'nombre': nombre,
        'email': email,
        'password': password,
      }),
    );

    if (res.statusCode != 201) {
      throw Exception(_errorMessage(res, 'Error al registrar usuario'));
    }
  }

  static Future<void> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      Uri.parse('$apiBase/auth/login'),
      headers: _jsonHeaders(),
      body: json.encode({'email': email, 'password': password}),
    );

    if (res.statusCode != 200) {
      throw Exception(_errorMessage(res, 'Error al iniciar sesion'));
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      throw Exception('El servidor no devolvio token');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  static Future<bool> hasToken() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  static Future<List<Empresa>> getEmpresas() async {
    final res = await http.get(
      Uri.parse(empresasBase),
      headers: await _authHeaders(),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as List;
      return data.map((e) => Empresa.fromJson(e)).toList();
    } else {
      throw Exception(_errorMessage(res, 'Error al listar'));
    }
  }

  static Future<Empresa> createEmpresa(Empresa e) async {
    final res = await http.post(
      Uri.parse(empresasBase),
      headers: await _authHeaders(),
      body: json.encode(e.toJson()),
    );
    if (res.statusCode == 200 || res.statusCode == 201) {
      return Empresa.fromJson(jsonDecode(res.body));
    } else {
      throw Exception(_errorMessage(res, 'Error al crear empresa'));
    }
  }

  static Future<Empresa> updateEmpresa(int id, Empresa e) async {
    final res = await http.put(
      Uri.parse('$empresasBase/$id'),
      headers: await _authHeaders(),
      body: json.encode(e.toJson()),
    );
    if (res.statusCode == 200) {
      return Empresa.fromJson(jsonDecode(res.body));
    } else {
      throw Exception(_errorMessage(res, 'Error al actualizar empresa'));
    }
  }

  static Future<void> deleteEmpresa(int id) async {
    final res = await http.delete(
      Uri.parse('$empresasBase/$id'),
      headers: await _authHeaders(),
    );
    if (res.statusCode != 200 && res.statusCode != 204) {
      throw Exception(_errorMessage(res, 'Error al eliminar'));
    }
  }

  static Future<List<Empleado>> getEmpleados(int empresaId) async {
    final res = await http.get(
      Uri.parse('$empresasBase/$empresaId/empleados'),
      headers: await _authHeaders(),
    );

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body) as List;
      return data.map((e) => Empleado.fromJson(e)).toList();
    }

    throw Exception(_errorMessage(res, 'Error al listar empleados'));
  }

  static Future<Empleado> createEmpleado(
    int empresaId,
    Empleado empleado,
  ) async {
    final res = await http.post(
      Uri.parse('$empresasBase/$empresaId/empleados'),
      headers: await _authHeaders(),
      body: json.encode(empleado.toJson()),
    );

    if (res.statusCode == 200 || res.statusCode == 201) {
      return Empleado.fromJson(jsonDecode(res.body));
    }

    throw Exception(_errorMessage(res, 'Error al crear empleado'));
  }

  static Map<String, String> _jsonHeaders() => {
    'Content-Type': 'application/json',
  };

  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Debes iniciar sesion');
    }

    return {..._jsonHeaders(), 'Authorization': 'Bearer $token'};
  }

  static String _errorMessage(http.Response res, String fallback) {
    try {
      final data = jsonDecode(res.body);
      if (data is Map<String, dynamic> && data['error'] != null) {
        return data['error'].toString();
      }
    } catch (_) {
      return fallback;
    }

    return fallback;
  }
}
