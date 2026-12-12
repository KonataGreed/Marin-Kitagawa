<div align="center">

# Marin Kitagawa

A simple WhatsApp bot written in Crystal.

![Crystal](https://img.shields.io/badge/Crystal-000000?style=for-the-badge&logo=crystal&logoColor=white)
![Termux](https://img.shields.io/badge/Termux-222222?style=for-the-badge&logo=android&logoColor=white)
![Linux](https://img.shields.io/badge/Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black)
![License](https://img.shields.io/github/license/KonataGreed/Marin-Kitagawa?style=for-the-badge)

</div>

## Install

```bash
git clone https://github.com/KonataGreed/Marin-Kitagawa.git
cd Marin-Kitagawa
bash run.sh
```

On Termux, run `pkg install git` first.

> [!IMPORTANT]
> A 64-bit system is recommended. On 32-bit, Crystal and shards must already be installed.

## Use

1. Choose **QR** or **Pairing code**.
2. Link it from WhatsApp, in **Linked devices**.
3. Send `!menu` or `.menu`.

> [!TIP]
> Change the prefix with `!prefixset`. Update the libraries with `bash run.sh update`.

## Commands

| Category | Commands |
| --- | --- |
| General | `menu` `help` `ping` `profile` `owner` |
| Stickers | `s` `sa` and more in the menu |
| Tools | `play` `ss` `pick` `roll` `info` |
| Groups | `kick` `ban` `warn` `tagall` `hidetag` `link` |
| Owner | `set` `mode` `calls` `prefixset` `addowner` `delowner` |

> [!WARNING]
> Never share your `session/` folder. It gives access to your account.
