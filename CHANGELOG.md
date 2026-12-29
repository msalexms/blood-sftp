# Changelog

## 0.14.1

For Blood 0.0.26. It does the same as 0.14.0, which is the one for Blood 0.0.23.

## 0.14.0

For Blood 0.0.23. With Blood 0.0.19, use 0.13.2.

- `Client.download_range`: a stretch of a file, without waiting.
- `Client.upload_at`: writes over a part of a file that exists, and leaves the rest as it was.
- `Download.is_done`: whether there is nothing left to ask for.

## 0.13.3

For Blood 0.0.23. It does the same as 0.13.2, which is the one for Blood 0.0.19.

## 0.13.2

- Fixed: `remove_tree("link/")` deleted what was inside of the folder that the link points to. Only the link goes now.
- Fixed: a server that gives sizes that add up to more than 64 bits ended the program.

## 0.13.1

For Blood 0.0.23. It does the same as 0.13.0, which is the one for Blood 0.0.19.

## 0.13.0

- `Server.computer` serves all the files of this computer. On Windows a path starts with its drive, as in
  `/C:/Users/me`, the form of OpenSSH for Windows, and `/` lists the drives.

## 0.12.0

- `sync` makes a folder like another over SFTP, in either direction, in the spirit of `rsync`: only what
  is missing, has another size or is newer is copied. It can compare contents, delete what the source
  doesn't have, leave names out, and by default only tells what it would do.
- `SyncWatch` is the service that gets each line of a sync and can stop it.

## 0.11.1

- **Security**: `Server` followed symbolic links out of its folder, and a client could make one: it could
  reach everything the account running the server can. Now links are followed only inside of the folder.
  Update if you use `Server` with clients you don't fully trust.
- `Server`: creating a file only if it is new no longer writes through a link.

## 0.11.0

- `Server`: an SFTP server for a folder, over any connection. `examples/serve` is a whole program.

## 0.10.0

- `Client.ask` asks for the attributes of a file without waiting, and `Question.answer` gives them when
  they arrive: to see from a loop whether a file changed.
- `Client.download_from` reads a file from a place on, as with a log that grows.

## 0.9.0

- `Process` and `Stream.Process` also work on Linux, with the same functions: `Process.ssh` runs
  `/usr/bin/ssh`. Programs that already use them need no change, and still write `sftp.WinPipeSys`.
- On Linux, writing to a program that has ended is an error like any other: `SIGPIPE` doesn't end
  yours, and how your program treats that signal is not changed.

## 0.8.0

- `Batch`: copy, move, remove, change modes, download and upload many files and whole folders in
  small steps, with progress, a list of what failed, and `cancel`.
- `Client.copy_data` copies between two open files without leaving the server, and
  `Client.upload_with` opens an upload with your own flags and attributes.
- `is_safe_local_name` says whether a name from a server can be a file on any system.
- A program that uses `Batch` adds `.Fs` to the `caps` of its `Dep`: a batch reads and writes local
  files. Others need no change.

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
