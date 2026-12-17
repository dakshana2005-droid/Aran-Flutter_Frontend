import 'package:flutter_test/flutter_test.dart';

import 'package:aran/modules/rescuelink/volunteers/models/volunteer_registration_models.dart';
import 'package:aran/modules/rescuelink/volunteers/repositories/volunteer_task_api_repository.dart';

Map<String, dynamic> _task(String stage, {bool mine = true}) => {
  'taskId': 'd1',
  'taskCode': 'DN-1',
  'stage': stage,
  'isAssignedToMe': mine,
  'pickedUpAtUtc': '2026-12-17T07:01:00Z',
  'destinationArrivedAtUtc':
      stage == 'ArrivedAtDestination' ? '2026-12-17T07:30:00Z' : null,
  'pickup': {'contactName': 'Kumar', 'area': 'Jaffna'},
  'dropoff': {'area': 'Jaffna', 'address': 'vaddu, jaffna'},
  'items': [
    {
      'deliveryItemId': 'item-1',
      'name': 'bags',
      'unit': 'tins',
      'plannedQuantity': 25,
      'pickedUpQuantity': 24,
    },
  ],
};

void main() {
  test('a server-collected task carries its collection record', () {
    final task = VolunteerTaskMapper.fromJson(_task('ArrivedAtDestination'));

    expect(task.pickupStage, VolunteerPickupStage.collected);
    expect(task.deliveryStage, VolunteerDeliveryStage.arrived);
    final record = task.collectionConfirmation;
    expect(record, isNotNull);
    expect(record!.items.single.itemId, 'item-1');
    expect(record.items.single.collectedQuantity, 24);
    expect(record.items.single.expectedQuantity, 25);
  });

  test('no collection record before pickup or for another volunteer', () {
    expect(
      VolunteerTaskMapper.fromJson(_task('Accepted')).collectionConfirmation,
      isNull,
    );
    expect(
      VolunteerTaskMapper.fromJson(
        _task('Collected', mine: false),
      ).collectionConfirmation,
      isNull,
    );
  });
}
