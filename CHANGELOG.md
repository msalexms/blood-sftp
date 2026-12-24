# Changelog

## 0.7.0

- `examples/over_ssh`: SFTP over [blood-ssh](https://github.com/msalexms/blood-ssh), with no other
  program. Its `link.blood` is a `Stream` to copy into your own.
- Compiles and is tested on Linux. `Process`, which runs OpenSSH, stays for Windows, and elsewhere
  fails with a message.

## 0.6.0

The rest of the protocol:

- Open files: `open`, `read_at`, `write_at`, `file_attrs`, `set_file_attrs`, `close_file`, and the
  flags to append and to create only.
- `set_attrs`, `make_dir_with`, `read_link` and `make_link`.
- `Attrs` has the owner, both times and extended attributes; `Entry` has `long_name`.
- Extensions: `supports`, `extended`, `replace`, `hard_link`, `sync` and `space`.

## 0.5.0

Read against draft-ietf-secsh-filexfer-02:

- Handles are closed also when a read, a write or a listing fails half way, and when the server
  refuses a piece of an upload.
- A server that doesn't speak version 3 is refused instead of misread.
- File names with a `/` in them, which could lead a copy or a delete out of its folder, are
  refused. So are handles over 256 bytes and more data than was asked for.
- A status without a message says what its code means; `status_name` gives that text.
- `remove_tree` on a link removes the link, not what it points to.
- `Upload.stored` no longer counts a piece the server refused.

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
