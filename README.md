# blood-sftp

**SFTP for Blood.** A SFTP (protocol version 3) client written in [Blood](https://github.com/anomalyco/blood), plus folder operations and safe remote path helpers.

The protocol is pure Blood. Encryption and authentication are left to OpenSSH: on Windows the bundled transport runs `ssh -s <host> sftp`, so your keys, `ssh-agent`, `~/.ssh/config` and `known_hosts` work as usual.

Requires Blood 0.0.19. Blood is pre-alpha, so expect this library to change with it.

## Install

In your `package.blood` (replace `OWNER` with the account that hosts the repository):

```blood
deps: [
    Dep { name: "sftp", source: .Git { url: "https://github.com/OWNER/blood-sftp", tag: "v0.6.0" }, allow_ffi: true }
]
```

Your own package also has to declare that it uses FFI, or `provide` of the transport is refused:

```blood
ffi: Ffi {}
```

Then run `blood pkg lock`.

## Use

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

## API

| Area | API |
| --- | --- |
| Session | `Client.connect`, or `Client.begin` and `finish_connect` to not wait; `realpath` |
| Files | `read_file`, `write_file`, `stat`, `lstat`, `rename`, `remove_file` |
| Without waiting | `Client.download` and `Client.upload`, then `poll` from your loop and `finish` |
| Attributes | `set_attrs`, `file_attrs`, `set_file_attrs`: size, owner, permissions and times |
| Open files | `open` with `FXF_` flags, `read_at`, `write_at`, `close_file` |
| Links | `read_link`, `make_link`, `hard_link` |
| Extensions | `supports`, `replace` (rename over a file), `sync`, `space`, `extended` |
| Folders | `list_dir`, `make_dir`, `make_dir_with`, `remove_dir`, `remove_tree`, `tree_size` |
| Paths | `join`, `parent`, `is_safe_name`, `unique_name` |
| Transport | `Process.ssh`, `Process.spawn`, `Stream.Process`, or your own `Stream` layer |

## Standards

SFTP version 3, [draft-ietf-secsh-filexfer-02](https://datatracker.ietf.org/doc/html/draft-ietf-secsh-filexfer-02),
the version OpenSSH speaks. `protocol_tests.blood` checks what the client does with servers that
break it. SSH itself (RFC 4251 to 4254) is OpenSSH's job.

Every request of the draft is covered. Of [OpenSSH's extensions](https://github.com/openssh/openssh-portable/blob/master/PROTOCOL),
`posix-rename`, `hardlink`, `fsync` and `statvfs` have their own function, used only when the server
announces them in the version known; `extended` sends any other. Links are made with the arguments
in the order of the draft or in OpenSSH's, which is the opposite, depending on what the server is.

## Limits

- The transport is Windows only; the codec and client run anywhere once you provide a `Stream`.
- Authentication cannot prompt: `ssh` runs with `BatchMode=yes`, so use a key or `ssh-agent`.
- `read_file` and `write_file` have one request in flight at a time, so they are slow over
  high-latency links; `Download` and `Upload` keep several.
- `read_file` and `write_file` hold the whole file in memory.
- The root package needs `ffi` approval for the Win32 symbols listed in `package.blood` (`Dep { allow_ffi: true }`).

## Develop

```sh
blood test
```

## License

MIT, see [LICENSE](LICENSE).
