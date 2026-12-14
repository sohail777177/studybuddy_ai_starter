import 'package:firebase_auth/firebase_auth.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/app_user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._firebaseAuth);

  final FirebaseAuth _firebaseAuth;

  @override
  Stream<AppUser?> watchAuthState() {
    return _firebaseAuth.authStateChanges().map((user) {
      if (user == null) return null;
      return AppUserModel.fromFirebaseUser(user).toEntity();
    });
  }

  @override
  AppUser? get currentUser {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;
    return AppUserModel.fromFirebaseUser(user).toEntity();
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Impossible de se connecter. Réessayez.');
      }
      return AppUserModel.fromFirebaseUser(user).toEntity();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e));
    } catch (_) {
      throw const AuthFailure('Une erreur inattendue est survenue.');
    }
  }

  @override
  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Impossible de créer le compte. Réessayez.');
      }
      await user.updateDisplayName(fullName.trim());
      await user.reload();
      final refreshed = _firebaseAuth.currentUser ?? user;
      return AppUserModel.fromFirebaseUser(refreshed).toEntity();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e));
    } on AuthFailure {
      rethrow;
    } catch (_) {
      throw const AuthFailure('Une erreur inattendue est survenue.');
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapFirebaseAuthError(e));
    } catch (_) {
      throw const AuthFailure('Impossible de se déconnecter.');
    }
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'L’adresse e-mail est invalide.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Cette adresse e-mail est déjà utilisée.';
      case 'weak-password':
        return 'Le mot de passe est trop faible (6 caractères minimum).';
      case 'operation-not-allowed':
        return 'La connexion par e-mail/mot de passe n’est pas activée.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez dans quelques instants.';
      case 'network-request-failed':
        return 'Aucune connexion. Vérifiez votre réseau et réessayez.';
      case 'channel-error':
        return 'Veuillez remplir tous les champs correctement.';
      default:
        return 'Une erreur est survenue. Veuillez réessayer.';
    }
  }
}
