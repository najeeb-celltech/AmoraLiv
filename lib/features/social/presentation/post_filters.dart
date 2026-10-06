import 'package:flutter/material.dart';

/// Lightweight Instagram-style ColorMatrix filters (no extra package).
class PostFilter {
  final String id;
  final String label;
  final List<double> matrix;

  const PostFilter(this.id, this.label, this.matrix);

  static const none = PostFilter('none', 'Original', <double>[
    1, 0, 0, 0, 0,
    0, 1, 0, 0, 0,
    0, 0, 1, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  static const all = <PostFilter>[
    none,
    PostFilter('clarendon', 'Clarify', <double>[
      1.2, 0, 0, 0, 8,
      0, 1.15, 0, 0, 8,
      0, 0, 1.1, 0, 12,
      0, 0, 0, 1, 0,
    ]),
    PostFilter('gingham', 'Soft', <double>[
      0.95, 0.05, 0, 0, 8,
      0, 0.95, 0.05, 0, 8,
      0.05, 0, 0.9, 0, 16,
      0, 0, 0, 1, 0,
    ]),
    PostFilter('moon', 'Moon', <double>[
      0.6, 0.3, 0.1, 0, 0,
      0.3, 0.6, 0.1, 0, 0,
      0.2, 0.2, 0.5, 0, 0,
      0, 0, 0, 1, 0,
    ]),
    PostFilter('lark', 'Lark', <double>[
      1.05, 0, 0, 0, 10,
      0, 1.15, 0, 0, 5,
      0, 0, 1.2, 0, 0,
      0, 0, 0, 1, 0,
    ]),
    PostFilter('reyes', 'Reyes', <double>[
      0.9, 0.1, 0.1, 0, 15,
      0.05, 0.95, 0.05, 0, 10,
      0.05, 0.05, 0.85, 0, 20,
      0, 0, 0, 1, 0,
    ]),
    PostFilter('juno', 'Juno', <double>[
      1.15, 0, 0.05, 0, 5,
      0, 1.05, 0, 0, 0,
      0.05, 0, 0.95, 0, 10,
      0, 0, 0, 1, 0,
    ]),
    PostFilter('aden', 'Aden', <double>[
      0.85, 0.1, 0.1, 0, 20,
      0.05, 0.9, 0.05, 0, 10,
      0.1, 0.05, 0.8, 0, 25,
      0, 0, 0, 1, 0,
    ]),
  ];
}

class FilteredImage extends StatelessWidget {
  final ImageProvider image;
  final PostFilter filter;
  final BoxFit fit;

  const FilteredImage({
    super.key,
    required this.image,
    required this.filter,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(filter.matrix),
      child: Image(image: image, fit: fit, width: double.infinity, height: double.infinity),
    );
  }
}
