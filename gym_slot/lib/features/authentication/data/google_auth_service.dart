import 'package:google_sign_in/google_sign_in.dart';
import 'package:gym_slot/core/network/api_client.dart';

/// Login Google untuk memperoleh ID token yang diverifikasi backend GymSlot.
class GoogleAuthService {
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: ApiConfig.googleClientId.isEmpty
        ? null
        : ApiConfig.googleClientId,
    scopes: const ['email', 'profile'],
  );

  Future<String?> signIn() async {
    final account = await _googleSignIn.signIn();
    if (account == null) return null;
    return (await account.authentication).idToken;
  }

  Future<void> signOut() => _googleSignIn.signOut();
}
