<p align="center"><img src=".github/header.svg" alt="blood-sftp: SFTP client and server, over any connection" width="100%"></p>

# blood-sftp

[![CI](https://github.com/msalexms/blood-sftp/actions/workflows/test.yml/badge.svg?branch=main)](https://github.com/msalexms/blood-sftp/actions/workflows/test.yml) [![Release](https://img.shields.io/github/v/release/msalexms/blood-sftp?color=d3202f)](https://github.com/msalexms/blood-sftp/releases) ![Blood 0.0.26](https://img.shields.io/badge/Blood-0.0.26-d3202f) ![Platforms: Linux, Windows](https://img.shields.io/badge/platform-Linux%20%7C%20Windows-grey) [![Licence: MIT](https://img.shields.io/badge/licence-MIT-grey)](LICENSE)

**An SFTP (protocol version 3) client and server for Blood.**

With folder operations and safe remote path helpers. The protocol is pure Blood and goes over any
connection: with [blood-ssh](https://github.com/msalexms/blood-ssh) everything down to the socket is
Blood, with no other program, and it can also use the OpenSSH that comes with the system, with your
`ssh-agent` and `~/.ssh/config`. No dependencies.

Requires Blood 0.0.26. With Blood 0.0.23, use [`v0.14.0`](https://github.com/msalexms/blood-sftp/tree/v0.14.0); with Blood 0.0.19, [`v0.13.2`](https://github.com/msalexms/blood-sftp/tree/v0.13.2). Blood is pre-alpha, so expect this library to change with it.

## Features

- Every request of the SFTP version 3 draft, as a client and as a server.
- Downloads and uploads in steps that never wait, with several requests in flight.
- `Batch`: copy, move, remove, change modes, download and upload whole folders, with progress and `cancel`.
- `sync`: makes a folder like another, in either direction, copying only what differs.
- OpenSSH extensions: rename over a file, hard links, `fsync`, free space and copies that stay on the server.
- A server for one folder or the whole computer (`/C:/Users/me` on Windows), over any connection.
- Names from a server are checked before they become local files.

## Install

In your `package.blood`:

```blood
deps: [
    Dep { name: "sftp", source: .Git { url: "https://github.com/msalexms/blood-sftp", tag: "v0.14.1" }, caps: [.Env, .Fs], allow_ffi: true }
]
```

Then run `blood pkg lock`. `.Fs` is only for `Batch`, `sync` and `Server`, which read and write local files.
Without it a program that doesn't use them still builds, but `blood check` refuses the library.
The dependency needs `allow_ffi: true` for the system functions listed in its `package.blood`.

## Quick start

Every call needs a `Stream`, the connection to the server's SFTP. With one in place:

```blood
fn copy(file: str, folder: str) needs { sftp.Stream, std.sys.Fs, std.sys.Stdio } fails { sftp.SftpError, std.sys.IoError } {
    let data = std.sys.Fs.read(file)?
    let server = sftp.Client.connect()?
    let there = sftp.join(folder, "copy.bin")
    server.write_file(there, data.view_of())?
    for e in server.list_dir(folder)? { std.sys.Stdio.write_out(std.bytes.of_str("${e.name}\n"))? }
    let back = server.read_file(there, data.len())?
    std.sys.Fs.write("$file.back", back)?
}
```

## Guide

### Many files, without stopping

A `Batch` works on files and whole folders in small steps, so a window can call `step` from its
loop and keep answering:

```blood
fn move_in(mut server: sftp.Client) needs { sftp.Stream, std.sys.Fs, std.sys.Stdio } fails { sftp.SftpError } {
    let batch = sftp.Batch.new([
        sftp.Task.Upload { path: "photos", to_dir: "/home/me" },
        sftp.Task.SetMode { path: "/home/me/photos", mode: 0o750, recursive: true },
        sftp.Task.Copy { from: "/home/me/photos", to_dir: "/home/me/backup" },
    ])
    while !batch.step(mut server)? {
        let p = batch.progress()
        std.sys.Stdio.eprintln("${p.name}: ${p.items} of ${p.found}, ${p.moved} of ${p.total} bytes")
    }
    for line in batch.problems() { std.sys.Stdio.eprintln(line) }
}
```

- An item that fails goes to `problems` and the rest goes on. `step` fails only when the connection
  is lost: then, or to stop, call `cancel`, which removes the file that was half written.
- `Copy`, `Download` and `Upload` never write over anything: a name already taken becomes `a copy.txt`.
  For `Move` it is a problem.
- Copies stay on the server when it has `copy-data`, as OpenSSH 9.0 and later do. Otherwise they go
  through your program.

### A folder like another

`sync` copies one way, from this computer or to it, only what is missing, has another size or is newer.
It tells each change to `SyncWatch`, a service of your program, and unless you say `dry_run: false` it
only tells what it would do:

```blood
layer Printed: sftp.SyncWatch needs { std.sys.Stdio } {
    fn line(text: str) { std.sys.Stdio.eprintln(text) }
    fn stopped() -> bool { false }
}

fn publish(mut server: sftp.Client) -> bool needs { sftp.Stream, sftp.SyncWatch, std.sys.Fs } fails { sftp.SftpError } {
    let done = sftp.sync(mut server, sftp.SyncOptions {
        upload: true, local: "/home/me/site", remote: "~/www", dry_run: false, delete: true, exclude: [".git", "*.log"],
    })?
    done.problems == 0
}
```

```
upload index.html (5120 bytes, newer)
delete old.html
Done: upload 1 file(s), 5120 bytes; delete 1; 14 already the same; 0 problem(s)
```

- `compare_content` reads the files of the same size on both sides instead of trusting their dates.
- `delete` removes what the source doesn't have. It is refused for a whole drive or file system and when
  the source has no files, and nothing is deleted if some copy failed.
- `exclude` leaves names alone on both sides, or paths from the root when they have a `/`. `*` and `?`
  don't go past a `/`.
- Symbolic links are skipped, with what is behind them. A file on one side and a folder on the other is a
  problem, and nothing inside is touched.
- A file that fails is a problem and the rest goes on. `sync` itself fails when it can't start, when the
  connection is lost, or with the message `Stopped` after `stopped` says so.

### Over blood-ssh

[examples/over_ssh](examples/over_ssh) is a whole program: it checks the server's key, logs in with
yours and copies a file there and back. [link.blood](examples/over_ssh/link.blood) is the `Stream`;
copy it into your program.

```blood
provide { OverSsh(socket, link) } {
    copy("notes.txt", "/home/me")?
}
```

### Over OpenSSH

`Process.ssh` runs the system's `ssh -s <host> sftp`, on Windows and Linux. The service is called
`WinPipeSys` on both:

```blood
namespace app

pub fn main() -> u8 {
    provide { std.sys.Host, sftp.WinPipeSys } {
        try { list_home()? } catch {
            _ => return 1,
        }
    }
    0
}

fn list_home() needs { sftp.WinPipeSys, std.sys.Env, std.sys.Stdio } fails { sftp.SftpError, std.sys.IoError } {
    let server = sftp.Process.ssh("user@example.com", 22)?
    defer server.close()
    provide { sftp.Stream.Process(server) } {
        let c = sftp.Client.connect()?
        for e in c.list_dir(c.realpath(".")?)? {
            std.sys.Stdio.write_out(std.bytes.of_str("${e.name}\n"))?
        }
    }
}
```

Here a function that isn't `main` provides `Stream.Process`, which calls the system, so your own package
also has to declare that it uses FFI:

```blood
ffi: Ffi {}
```

### A server

`Server` serves a folder of this computer. It takes bytes and leaves bytes, so it works over
anything: a channel of SSH, a pipe or memory. [examples/serve](examples/serve) is a whole one for
the standard input and output, that `sftp -D` can use.

```blood
let server = sftp.Server.new("/srv/files", "/")
while std.sys.Stdio.read_in_max(mut input, 65536)? > 0 {
    server.turn(mut input, mut out)?
    std.sys.Stdio.write_out(out.view_of())?
    out.clear()
}
server.close()
```

**What a client can reach.** Whoever has the connection can read, write and delete in the folder, and
nothing outside of it: neither with `..` nor through symbolic links, which are followed only while they
stay inside. A client can still make a link to any place, which other programs may follow. The links are
checked just before each operation, so if a program you don't trust can change the folder at the same
time, serve it from an account that has nothing else.

## API

| Area | API |
| --- | --- |
| Session | `Client.connect`, or `Client.begin` and `finish_connect` to not wait; `realpath` |
| Files | `read_file`, `write_file`, `stat`, `lstat`, `rename`, `remove_file` |
| Without waiting | `Client.download` (or `download_from`, or `download_range` for a stretch) and `Client.upload` (or `upload_with`, or `upload_at` to write over a part), then `poll` from your loop and `finish`; `Client.ask` and `Question.answer` for the attributes |
| Attributes | `set_attrs`, `file_attrs`, `set_file_attrs`: size, owner, permissions and times |
| Open files | `open` with `FXF_` flags, `read_at`, `write_at`, `close_file` |
| Links | `read_link`, `make_link`, `hard_link` |
| Extensions | `supports`, `replace` (rename over a file), `sync`, `space`, `copy_data`, `extended` |
| Folders | `list_dir`, `make_dir`, `make_dir_with`, `remove_dir`, `remove_tree`, `tree_size` |
| Many files, in steps | `Batch.new` with a list of `Task`, then `step`, `progress`, `problems` and `cancel` |
| Sync | `sync` with `SyncOptions`, which gives a `SyncResult`; the `SyncWatch` service gets each line and can stop it |
| Server | `Server.new`, `turn` and `close` |
| Paths | `join`, `parent`, `is_safe_name`, `is_safe_local_name`, `unique_name` |
| Connection | the `Stream` service: [link.blood](examples/over_ssh/link.blood), your own layer, or `Process.ssh`, `Process.spawn` and `Stream.Process` |

## Platforms

Linux and Windows. Every change is tested on Linux, the client also against OpenSSH's server and this
library's server also with OpenSSH's `sftp`.

## Standards

SFTP version 3, [draft-ietf-secsh-filexfer-02](https://datatracker.ietf.org/doc/html/draft-ietf-secsh-filexfer-02),
the version OpenSSH speaks. A server that speaks another version is refused. `protocol_tests.blood`
checks what the client does with servers that break it. SSH itself (RFC 4251 to 4254) is in blood-ssh.

Every request of the draft is covered. Of [OpenSSH's extensions](https://github.com/openssh/openssh-portable/blob/master/PROTOCOL):

| Extension | Client | Server |
| --- | --- | --- |
| `posix-rename@openssh.com`, `hardlink@openssh.com`, `fsync@openssh.com` | yes | yes |
| `copy-data` | yes | yes |
| `statvfs@openssh.com` | yes | no |
| any other | `extended` sends it | answered as unsupported |

The client uses an extension's own function only when the server announces it in the version known.
Links are made with the arguments in the order of the draft or in OpenSSH's, which is the opposite,
depending on what the server is; this library's server announces OpenSSH's extensions and takes
OpenSSH's order. `own_server_tests.blood` runs the same work against it as against OpenSSH's own.

## Limits

- `Process` is for Windows and Linux; elsewhere it fails with a message. It can't ask for a password:
  `ssh` runs with `BatchMode=yes`, so use a key or `ssh-agent`. On Linux it is `/usr/bin/ssh`.
- With a `Process`, writing blocks when the child isn't reading, and a child that can't write its own
  output stops reading. `Client` reads its answers in time; a program that uses `Stream` directly must
  do so too.
- A packet from the other side may be 1 MiB at most.
- `read_file` and `write_file` have one request in flight at a time, so they are slow over
  high-latency links; `Download` and `Upload` keep several.
- `read_file` and `write_file` hold the whole file in memory.
- A `Batch` moves one file at a time and each small file costs several round trips, so thousands of
  them over a distant server are slow. Listing a very large folder is a single step.
- When no answer has arrived, `step` returns at once: don't call it in a tight loop.
- A `Batch` doesn't keep dates, nor permissions between the server and your disk. Copies on the server
  keep them, except the setuid, setgid and sticky bits of files.
- A `Batch` doesn't follow links to folders: it reports them, `Remove` takes away the link, and a
  recursive `SetMode` skips links. For a link to a file, it copies or transfers the file.
- `sync` waits until it ends, and copies one file after another. It keeps no dates or permissions: a new
  file has the date of its copy, so with clocks that disagree a file can be copied again, or a change of
  the same size be missed; `compare_content` avoids both. A file that is replaced keeps its permissions.
  An upload is written over the old file, and removed if it fails half way.
- With `sync`, a name on the server that Windows doesn't take ends a download before anything changes,
  unless it is excluded.
- Names that Windows doesn't take (`a:b`, `nul`, `x.`) are not downloaded on any system, and are
  reported. Names that aren't UTF-8 are reported too.
- `Server` doesn't tell owners or free space. On Windows it doesn't change permissions, and names that
  Windows takes for something else (`a:b`, `nul`, `x.`) are refused.
- After `cancel`, folders and files already finished stay.
- `Move` is a rename: the server refuses it between two of its disks.

## Development

```sh
blood test
```

On Linux some tests run OpenSSH's `/usr/lib/openssh/sftp-server`.

## Related

- [blood-ssh](https://github.com/msalexms/blood-ssh): the SSH connection under it, with no external program.
- [blood-credentials](https://github.com/msalexms/blood-credentials): keeps passwords and passphrases in the system's keyring.

## Licence

MIT, see [LICENSE](LICENSE).
