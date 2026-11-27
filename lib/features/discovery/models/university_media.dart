/// Editorial university content from Wikipedia and licensed Wikimedia media.
/// These are supplementary sources, not admissions or employment verification.
class UniversityMedia {
  const UniversityMedia({
    this.summary = '',
    this.shortDescription = '',
    this.heroImage,
    this.sourceUrl,
    this.foundedYear,
    this.gallery = const [],
  });

  final String summary;
  final String shortDescription;
  final String? heroImage, sourceUrl;
  final int? foundedYear;
  final List<UniversityImage> gallery;
}

class UniversityImage {
  const UniversityImage({
    required this.url,
    required this.descriptionUrl,
    this.title = 'Wikimedia photograph',
    this.artist = '',
    this.license = '',
  });

  final String url, descriptionUrl, title, artist, license;
}
