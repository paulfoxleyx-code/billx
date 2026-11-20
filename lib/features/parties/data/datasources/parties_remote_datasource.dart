import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/parties_summary_model.dart';
import '../models/party_item_model.dart';
import 'parties_mock_datasource.dart';

/// Clean Architecture Remote DataSource for Parties/Clients feature.
/// Communicates with Node.js/Express backend via [DioClient] with automatic JWT Bearer authentication.
class PartiesRemoteDataSource implements PartiesDataSource {
  final DioClient dioClient;
  final PartiesMockDataSource? fallbackMock;

  PartiesRemoteDataSource({
    required this.dioClient,
    this.fallbackMock,
  });

  @override
  Future<void> addParty(PartyItemModel party) async {
    try {
      final response = await dioClient.post(
        ApiEndpoints.parties,
        data: party.toJson(),
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        if (fallbackMock != null) {
          await fallbackMock!.addParty(party);
        }
        return;
      }
    } catch (_) {
      if (fallbackMock != null) {
        await fallbackMock!.addParty(party);
        return;
      }
      rethrow;
    }
  }

  @override
  Future<List<PartyItemModel>> getParties() async {
    try {
      final response = await dioClient.get(ApiEndpoints.parties);
      if (response.statusCode == 200 && response.data != null) {
        final list = response.data['data'] as List<dynamic>?;
        if (list != null && list.isNotEmpty) {
          return list
              .map((e) => PartyItemModel.fromJson(e as Map<String, dynamic>))
              .toList();
        }
      }
    } catch (_) {}

    if (fallbackMock != null) {
      return fallbackMock!.getParties();
    }
    return [];
  }

  @override
  Future<PartiesSummaryModel> getPartiesSummary() async {
    try {
      final response = await dioClient.get(ApiEndpoints.parties);
      if (response.statusCode == 200 && response.data != null) {
        final summary = response.data['summary'] as Map<String, dynamic>?;
        if (summary != null) {
          return PartiesSummaryModel(
            totalOutstanding: (summary['totalOutstanding'] as num?)?.toDouble() ?? 0.0,
            unpaidInvoicesCount: (summary['unpaidInvoicesCount'] as num?)?.toInt() ?? 0,
            totalPartiesCount: (summary['totalPartiesCount'] as num?)?.toInt() ?? 0,
          );
        }
      }
    } catch (_) {}

    if (fallbackMock != null) {
      return fallbackMock!.getPartiesSummary();
    }
    return const PartiesSummaryModel(
      totalOutstanding: 0.0,
      unpaidInvoicesCount: 0,
      totalPartiesCount: 0,
    );
  }

  @override
  Future<void> deleteParty(String partyId) async {
    try {
      await dioClient.delete('${ApiEndpoints.parties}/$partyId');
    } catch (_) {}
    if (fallbackMock != null) {
      await fallbackMock!.deleteParty(partyId);
    }
  }
}
