/// Student identity returned by Laravel /auth/me and /auth/login.
class AuthUser {
  const AuthUser({required this.id,required this.name,required this.email});
  final String id,name,email;
  factory AuthUser.fromJson(Map<dynamic,dynamic> m) => AuthUser(id:m['id'].toString(),
    name:m['name']?.toString()??'',email:m['email']?.toString()??'');
}
