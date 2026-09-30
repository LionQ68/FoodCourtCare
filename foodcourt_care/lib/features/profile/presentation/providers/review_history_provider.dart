import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_client.dart';
import '../../data/repositories/customer_review_repository.dart';
import '../../domain/models/customer_review.dart';

final customerReviewRepositoryProvider = Provider<CustomerReviewRepository>((
  ref,
) {
  return CustomerReviewRepository(ref.watch(apiClientProvider));
});

final reviewHistoryProvider = FutureProvider.autoDispose<List<CustomerReview>>((
  ref,
) {
  return ref.watch(customerReviewRepositoryProvider).getReviews();
});
