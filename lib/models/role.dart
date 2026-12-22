enum Role {
  raja('രാജാവ്', 'Raja', 1000),
  manthri('മന്ത്രി', 'Manthri', 900),
  rani('റാണി', 'Rani', 800),
  police('പോലീസ്', 'Police', 500),
  pattalam('പട്ടാളം', 'Pattalam', 600),
  judge('ജഡ്ജി', 'Judge', 500),
  doctor('ഡോക്ടർ', 'Doctor', 400),
  praja('പ്രജ', 'Praja', 100),
  kallan('കള്ളൻ', 'Kallan', 0);

  /// Name in Malayalam
  final String malayalam;

  /// Name in English
  final String english;

  /// Normal points for this role (Police and Kallan are special, see ScoreCalculator)
  final int points;

  const Role(this.malayalam, this.english, this.points);
}
