import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/entities/visitor.dart';
import 'visitor_repository.dart';

class SupabaseVisitorRepository implements VisitorRepository {
  SupabaseVisitorRepository(this._client, this._employeeId);

  final SupabaseClient _client;
  final String _employeeId;

  static const _columns =
      'id,name,organization,designation,mobile,email,country,created_at,updated_at,created_by,visiting_card_path,visiting_card_back_path,lead_priority,follow_up_status';

  StorageFileApi get _cards => _client.storage.from('visiting-cards');

  @override
  Future<String> getExhibitionName() async {
    final row = await _client
        .from('exhibition_settings')
        .select('name')
        .eq('id', 1)
        .single();
    return row['name'] as String;
  }

  @override
  Future<void> saveExhibitionName(String name) async {
    await _client
        .from('exhibition_settings')
        .update({'name': name})
        .eq('id', 1)
        .select('id')
        .single();
  }

  @override
  Future<List<Visitor>> list() async {
    const pageSize = 250;
    final visitors = <Visitor>[];
    for (var offset = 0; ; offset += pageSize) {
      final rows = await _client
          .from('visitors')
          .select(_columns)
          .order('created_at', ascending: false)
          .order('id')
          .range(offset, offset + pageSize - 1);
      visitors.addAll(rows.map(_fromRow));
      if (rows.length < pageSize) return visitors;
    }
  }

  @override
  Future<Visitor?> find(String id) async {
    if (!RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$').hasMatch(id)) {
      return null;
    }
    final row = await _client
        .from('visitors')
        .select(_columns)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : _fromRow(row);
  }

  @override
  Future<void> save(Visitor visitor, {Visitor? previous}) async {
    final cards = [visitor.card, visitor.backCard];
    final paths = cards
        .map(
          (card) => card == null
              ? null
              : card.storagePath ??
                    '$_employeeId/${visitor.id}/${card.uploadId}',
        )
        .toList();
    final values = {
      'name': visitor.name,
      'organization': visitor.organization,
      'designation': visitor.designation,
      'mobile': visitor.mobile,
      'email': visitor.email,
      'country': visitor.countryCode,
      'visiting_card_path': paths[0],
      'visiting_card_back_path': paths[1],
      'lead_priority': visitor.priority.name,
      'follow_up_status': visitor.followUp.name,
    };
    try {
      for (final (index, card) in cards.indexed) {
        if (card?.bytes != null) {
          await _uploadCard(paths[index]!, card!.bytes!, card.mimeType!);
        }
      }
      if (previous == null) {
        await _client.from('visitors').insert({'id': visitor.id, ...values});
      } else {
        final result = await _client
            .from('visitors')
            .update(values)
            .eq('id', visitor.id)
            .eq('updated_at', previous.updatedAt!)
            .select('id')
            .maybeSingle();
        if (result == null) throw const VisitorChangedException();
      }
    } catch (error) {
      // A response can be lost after the server commits a write. Confirm first.
      Visitor? saved;
      try {
        saved = await find(visitor.id);
      } catch (_) {
        // The database may still be unreachable. Storage RLS protects linked cards.
      }
      if (saved == null || !_matches(saved, visitor, paths)) {
        for (final (index, card) in cards.indexed) {
          if (card?.bytes != null) await _removeUnlinkedCard(paths[index]!);
        }
        rethrow;
      }
    }
    for (final priorPath in [
      previous?.card?.storagePath,
      previous?.backCard?.storagePath,
    ]) {
      if (priorPath != null && !paths.contains(priorPath)) {
        await _removeUnlinkedCard(priorPath);
      }
    }
  }

  @override
  Future<void> delete(Visitor visitor) async {
    try {
      final result = await _client
          .from('visitors')
          .delete()
          .eq('id', visitor.id)
          .eq('updated_at', visitor.updatedAt!)
          .select('id')
          .maybeSingle();
      if (result == null && await find(visitor.id) != null) {
        throw const VisitorChangedException();
      }
    } catch (_) {
      if (await find(visitor.id) != null) rethrow;
    }
    for (final path in [
      visitor.card?.storagePath,
      visitor.backCard?.storagePath,
    ]) {
      if (path != null) await _removeUnlinkedCard(path);
    }
  }

  @override
  Future<Uint8List> downloadCard(String path) async {
    var session = _client.auth.currentSession;
    if (session != null && session.isExpired) {
      session = (await _client.auth.refreshSession()).session;
    }
    if (session == null) {
      throw const StorageException(
        'Employee session required.',
        statusCode: '401',
      );
    }

    final cards = _cards;
    final base = Uri.parse(cards.url);
    final uri = base.replace(
      pathSegments: [
        ...base.pathSegments.where((segment) => segment.isNotEmpty),
        'object',
        'authenticated',
        'visiting-cards',
        ...path.split('/'),
      ],
    );
    final headers = {
      ...cards.headers,
      'Authorization': 'Bearer ${session.accessToken}',
    };
    try {
      final response = await http.get(uri, headers: headers);
      if (response.statusCode == 200) return response.bodyBytes;
      if (!const {400, 403, 404}.contains(response.statusCode)) {
        throw StorageException(
          'Visiting card download failed.',
          statusCode: response.statusCode.toString(),
        );
      }
    } on http.ClientException {
      // A browser can reject the direct request before exposing its status.
    }

    // The deployed policy also permits employee-authorized short-lived links.
    final signedUrl = await cards.createSignedUrl(path, 60);
    final signedResponse = await http.get(Uri.parse(signedUrl));
    if (signedResponse.statusCode != 200) {
      throw StorageException(
        'Visiting card download failed.',
        statusCode: signedResponse.statusCode.toString(),
      );
    }
    return signedResponse.bodyBytes;
  }

  Future<void> _uploadCard(
    String path,
    Uint8List bytes,
    String mimeType,
  ) async {
    try {
      await _cards.uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: mimeType, cacheControl: '0'),
      );
    } on StorageException catch (error) {
      // Retrying the same selection can encounter an object from a previous attempt.
      if (error.statusCode != '409' ||
          !listEquals(bytes, await downloadCard(path))) {
        rethrow;
      }
    }
  }

  Future<void> _removeUnlinkedCard(String path) async {
    try {
      await _cards.remove([path]);
    } on Exception {
      // An unlinked card remains private if Storage cleanup has to be retried.
    }
  }

  bool _matches(Visitor saved, Visitor input, List<String?> paths) =>
      saved.name == input.name &&
      saved.organization == input.organization &&
      saved.designation == input.designation &&
      saved.mobile == input.mobile &&
      saved.email == input.email &&
      saved.countryCode == input.countryCode &&
      saved.priority == input.priority &&
      saved.followUp == input.followUp &&
      saved.card?.storagePath == paths[0] &&
      saved.backCard?.storagePath == paths[1];

  Visitor _fromRow(Map<String, dynamic> row) => Visitor(
    id: row['id'] as String,
    name: row['name'] as String,
    organization: row['organization'] as String,
    designation: row['designation'] as String,
    mobile: row['mobile'] as String,
    email: row['email'] as String,
    countryCode: row['country'] as String,
    createdAt: DateTime.parse(row['created_at'] as String),
    updatedAt: row['updated_at'] as String,
    createdBy: row['created_by'] as String,
    priority: LeadPriority.values.byName(
      row['lead_priority'] as String? ?? 'normal',
    ),
    followUp: FollowUpStatus.values.byName(
      row['follow_up_status'] as String? ?? 'none',
    ),
    card: row['visiting_card_path'] == null
        ? null
        : VisitingCard.stored(row['visiting_card_path'] as String),
    backCard: row['visiting_card_back_path'] == null
        ? null
        : VisitingCard.stored(row['visiting_card_back_path'] as String),
  );
}
