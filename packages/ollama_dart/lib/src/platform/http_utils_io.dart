import 'dart:io' show SocketException;

/// IO implementation that checks if an error is a [SocketException].
bool isSocketException(Object error) => error is SocketException;
