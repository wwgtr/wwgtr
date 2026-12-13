/// The app's own Telegram updates channel.
///
/// Unlike the separate "Tech Castle" cross-promotion link, this one is the
/// app's own channel and is kept as a plain, readable constant.
class TelegramChannelLink {
  TelegramChannelLink._();

  static const String username = 'techcsl';

  /// Deep link that opens directly in the Telegram app when it's installed.
  static const String appUri = 'tg://resolve?domain=$username';

  /// Web fallback, also works when Telegram isn't installed.
  static const String webUrl = 'https://t.me/$username';
}
