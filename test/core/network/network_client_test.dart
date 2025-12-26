import 'package:clean_pokidex/core/network/network_exception.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dio/dio.dart';
import 'package:clean_pokidex/core/network/network_client.dart';

class MockInterceptors extends Mock implements Interceptors {}

class MockDio extends Mock implements Dio {
  @override
  Interceptors get interceptors => MockInterceptors();
}

void main() {
  late DioNetworkClient networkClient;
  late MockDio mockDio;

  setUp(() {
    mockDio = MockDio();
    networkClient = DioNetworkClient(
      dio: mockDio,
      baseUrl: 'https://pokeapi.co/api/v2',
    );
  });

  group('NetworkClient', () {
    test('should perform GET request successfully', () async {
      // Arrange
      final tResponse = Response(
        data: {'key': 'value'},
        statusCode: 200,
        requestOptions: RequestOptions(path: '/test'),
      );

      when(
        () => mockDio.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) async => tResponse);

      // Act
      final result = await networkClient.get('/test');

      // Assert
      expect(result, equals(tResponse));
      verify(
        () => mockDio.get('/test', queryParameters: null, options: null),
      ).called(1);
    });

    test(
      'should handle DioException and throw appropriate exception',
      () async {
        // Arrange
        when(
          () => mockDio.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/test'),
            type: DioExceptionType.connectionTimeout,
          ),
        );

        // Act & Assert
        expect(
          () => networkClient.get('/test'),
          throwsA(isA<TimeoutException>()),
        );
      },
    );

    test('should throw HttpException for bad response', () async {
      // Arrange
      when(
        () => mockDio.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/test'),
          type: DioExceptionType.badResponse,
          response: Response(
            statusCode: 404,
            statusMessage: 'Not Found',
            requestOptions: RequestOptions(path: '/test'),
          ),
        ),
      );

      // Act & Assert
      expect(() => networkClient.get('/test'), throwsA(isA<HttpException>()));
    });
  });
}
