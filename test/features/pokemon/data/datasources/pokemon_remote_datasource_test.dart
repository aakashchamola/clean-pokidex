import 'dart:convert';
import 'package:clean_pokidex/core/error/exceptions.dart';
import 'package:clean_pokidex/core/network/network_client.dart' as net;
import 'package:clean_pokidex/core/network/network_exception.dart'
    as net
    show NetworkException;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dio/dio.dart';
import 'package:clean_pokidex/features/pokemon/data/datasources/pokemon_remote_datasource.dart';
import 'package:clean_pokidex/features/pokemon/data/models/pokemon_model.dart';
import 'dart:io';

class MockNetworkClient extends Mock implements net.NetworkClient {}

void main() {
  late PokemonRemoteDataSourceImpl dataSource;
  late MockNetworkClient mockNetworkClient;

  setUp(() {
    mockNetworkClient = MockNetworkClient();
    dataSource = PokemonRemoteDataSourceImpl(client: mockNetworkClient);
  });

  group('fetchPokemonDetail', () {
    const tName = 'pikachu';
    late PokemonModel tPokemonModel;
    late Map<String, dynamic> tJsonData;

    setUp(() async {
      final file = File('test/fixtures/pokemon_detail.json');
      final jsonString = await file.readAsString();
      tJsonData = json.decode(jsonString);
      tPokemonModel = PokemonModel.fromJson(tJsonData);
    });

    test('should perform GET request on correct endpoint', () async {
      // Arrange
      when(
        () => mockNetworkClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: tJsonData,
          statusCode: 200,
          requestOptions: RequestOptions(path: '/pokemon/$tName'),
        ),
      );

      // Act
      await dataSource.fetchPokemonDetail(tName);

      // Assert
      verify(() => mockNetworkClient.get('/pokemon/$tName'));
    });

    test('should return PokemonModel when response code is 200', () async {
      // Arrange
      when(
        () => mockNetworkClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          data: tJsonData,
          statusCode: 200,
          requestOptions: RequestOptions(path: '/pokemon/$tName'),
        ),
      );

      // Act
      final result = await dataSource.fetchPokemonDetail(tName);

      // Assert
      expect(result, equals(tPokemonModel));
    });

    test(
      'should throw ServerException when response code is not 200',
      () async {
        // Arrange
        when(
          () => mockNetworkClient.get(
            any(),
            queryParameters: any(named: 'queryParameters'),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) async => Response(
            data: 'Something went wrong',
            statusCode: 404,
            requestOptions: RequestOptions(path: '/pokemon/$tName'),
          ),
        );

        // Act
        final call = dataSource.fetchPokemonDetail(tName);

        // Assert
        expect(() => call, throwsA(isA<ServerException>()));
      },
    );

    test('should throw ServerException when network error occurs', () async {
      // Arrange
      when(
        () => mockNetworkClient.get(
          any(),
          queryParameters: any(named: 'queryParameters'),
          options: any(named: 'options'),
        ),
      ).thenThrow(net.NetworkException('Network error'));

      // Act
      final call = dataSource.fetchPokemonDetail(tName);

      // Assert
      expect(() => call, throwsA(isA<ServerException>()));
    });
  });
}
