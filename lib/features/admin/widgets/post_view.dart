import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../shared/widgets/network_photo.dart';
import '../admin_language.dart';

/// What a recommendation says: its photos, title, text and place. Shared by
/// the queue and by Reports, which opens the reported one.
class PostView extends StatelessWidget {
  final Map<String, dynamic> post;
  const PostView(this.post, {super.key});

  /// The tagged business, park or event, or the place it asks to add.
  static String place(Map<String, dynamic> p) {
    final hood = (p['neighborhoods'] as Map?)?['name'] as String?;
    final newName = p['new_place_name'] as String?;
    if (newName != null) {
      final kind = p['new_place_kind'] == 'park' ? tr('פארק', 'Park') : tr('עסק', 'Business');
      return [tr('מקום חדש: $newName', 'New place: $newName'), kind, ?hood].join(' · ');
    }
    final business = p['businesses'] as Map?;
    final event = (p['events'] as Map?)?['title'] as String?;
    final name = business?['name'] as String? ?? event;
    if (name == null) return tr('המקום כבר לא קיים', 'The place no longer exists');
    return [if (event != null) tr('אירוע: $name', 'Event: $name') else name, ?hood].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final title = (post['title'] as String?)?.trim() ?? '';
    final photos = (post['photos'] as List?)?.whereType<String>().toList() ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(place(post), style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13, color: AppColors.adminTextMedium)),
        if (title.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(title, style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.adminTextDark)),
        ],
        const SizedBox(height: 4),
        Text(post['body'] as String? ?? '', style: TextStyle(fontFamily: AppFonts.rubik, fontSize: 13, height: 1.5, color: AppColors.grayText)),
        if (photos.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final url in photos)
                InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => Dialog(
                      child: InteractiveViewer(child: NetworkPhoto(url: url, fit: BoxFit.contain, icon: IconsaxPlusLinear.gallery)),
                    ),
                  ),
                  child: NetworkPhoto(url: url, width: 88, height: 88, radius: BorderRadius.circular(8), icon: IconsaxPlusLinear.gallery),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
