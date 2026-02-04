enum MessageLoadingState {
  initial,
  loading,
  loaded,
  error,
}

enum ChatType {
  private('private'),
  group('group'),
  channel('channel');

  final String value;
  const ChatType(this.value);
}

enum MessageType {
  text('text'),
  image('image'),
  file('file'),
  voice('voice');

  final String value;
  const MessageType(this.value);
}

enum CrossPostVisibility {
  public('public'),
  private('private'),
  channel('channel');

  final String value;
  const CrossPostVisibility(this.value);
}

enum UserRole {
  owner('owner'),
  admin('admin'),
  moderator('moderator'),
  member('member');

  final String value;
  const UserRole(this.value);
}