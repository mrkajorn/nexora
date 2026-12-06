import '../repositories/ai_advisor_repository.dart';

class GeneratePlainInsightsUseCase {
  const GeneratePlainInsightsUseCase(this._repository);

  final AiAdvisorRepository _repository;

  Future<UniverseBundle> call() {
    return _repository.getFullUniverseInsights();
  }
}
