/// Message sent to a friend who does not have a hobit account yet.
class InviteMessage {
  InviteMessage._();

  /// Where a friend can get the app. Change this when there is a store page.
  static const url = 'https://github.com/ranagrgn/hobit';

  static String text({required String myName, String? myNickname}) {
    final findMe = myNickname == null ? '' : ' (find me as @$myNickname)';
    return 'Hi! I am building habits with hobit and I want to do one with you. '
        'Get the app here, create an account, then I can add you$findMe:\n$url\n'
        '$myName';
  }
}
