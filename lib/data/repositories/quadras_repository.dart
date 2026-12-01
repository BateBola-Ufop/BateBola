import 'package:batebola/domain/models/quadra.dart';

abstract class QuadrasRepository {
  Future<int> addQuadra(Quadra quadra);
  Future<List<Quadra>> getQuadras();
  Future<bool> updateQuadra(Quadra quadra);
  Future<bool> deleteQuadra(int id);
}