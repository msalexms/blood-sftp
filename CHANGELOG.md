# Changelog

## 0.4.0

- `Client.begin`, `Client.finish_connect` and `Process.abort` connect without blocking the caller.

## 0.3.0

- `Client.download` and `Client.upload` move a file in steps that never wait, with several
  requests in flight; other calls can be made in between.
- Breaking: a `Stream` layer must implement `ready`.

## 0.2.0

- `Process.ssh_with` takes your own `ssh` options (key, jump host...).
- Connections now time out instead of hanging.

## 0.1.0

First version, extracted from the Blood port of ams-term.
