import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vitafolio/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:vitafolio/features/auth/data/datasources/auth_token_storage.dart';
import 'package:vitafolio/features/auth/data/datasources/google_sign_in_service.dart';
import 'package:vitafolio/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:vitafolio/features/auth/domain/repositories/auth_repository.dart';

final Provider<AuthTokenStorage> authTokenStorageProvider =
    Provider<AuthTokenStorage>((ref) {
      return SecureAuthTokenStorage();
    });

final Provider<GoogleSignInClient> googleSignInClientProvider =
    Provider<GoogleSignInClient>((ref) {
      return GoogleSignInService();
    });

final Provider<AuthRemoteDataSource> authRemoteDataSourceProvider =
    Provider<AuthRemoteDataSource>((ref) {
      return AuthRemoteDataSource(
        tokenStorage: ref.watch(authTokenStorageProvider),
      );
    });

final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>((
  ref,
) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    tokenStorage: ref.watch(authTokenStorageProvider),
    googleSignInClient: ref.watch(googleSignInClientProvider),
  );
});
