import 'dart:io';

bool ehErroRede(Object erro) {
  return erro is SocketException || erro is HttpException;
}
