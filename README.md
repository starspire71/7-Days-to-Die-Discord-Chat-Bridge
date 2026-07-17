# 7dtd-discord-bridge

A Docker wrapper for running [Dishorde](https://github.com/LakeYS/Dishorde)
— an existing, open-source, two-way Discord ⇄ 7 Days to Die chat bridge —
against a self-hosted 7 Days to Die dedicated server. No custom code here;
this repo is just the `Dockerfile` and setup instructions to run Dishorde
cleanly as its own container, alongside your game server on an isolated
Docker network.

7 Days to Die has a built-in Telnet console (no mods needed), which is
what Dishorde talks to.

## 1. Enable Telnet on your server

In `serverconfig.xml`, confirm/set:
```xml
<property name="TelnetEnabled" value="true"/>
<property name="TelnetPassword" value="something-long-and-random"/>
<property name="TelnetPort" value="8081"/>
```
Restart the server if you changed anything.

## 2. Create the Discord bot application

1. [Discord Developer Portal](https://discord.com/developers/applications) → New Application → Bot → copy the token
2. Enable **Message Content Intent** under Privileged Gateway Intents
3. OAuth2 → URL Generator → `bot` scope, permissions **View Channels**, **Send Messages**, **Read Message History** (Embed Links / Use External Emojis optional) → invite it to your server
4. Enable Developer Mode in Discord (User Settings → Advanced), right-click your target channel → Copy Channel ID

## 3. Docker networking

Put your 7 Days to Die server container and this bridge on the same
custom Docker network so they can reach each other by name without
publishing the Telnet port anywhere else:
```bash
docker network create 7d2d-bridge-net
```
Set your game server container's network to that custom network (exact
steps depend on your setup — Unraid: edit the container → Network Type →
select the custom network → Apply).

## 4. Download Dishorde

```bash
mkdir 7dtd-discord-bridge-deploy && cd 7dtd-discord-bridge-deploy
curl -L https://github.com/LakeYS/Dishorde/releases/download/v2.2.1/Dishorde.tar.gz -o dishorde.tar.gz
tar -xzf dishorde.tar.gz --strip-components=1
rm dishorde.tar.gz
```
Then copy this repo's `Dockerfile` into that same folder.

## 5. Configure Dishorde

```bash
cp config.example.json config.json
nano config.json
```
Set:
- **password** → your Telnet password from step 1
- **ip** → your game server container's **name** (e.g. `7DaysToDie`) — since both containers share the custom network, this resolves automatically
- **port** → your `TelnetPort` (8081 by default)
- **token** → your Discord bot token
- **channel** → your Discord channel ID

## 6. Build and run

```bash
docker build -t 7dtd-discord-bridge .
docker run -d \
  --name 7dtd-discord-bridge \
  --network 7d2d-bridge-net \
  --restart unless-stopped \
  -v $(pwd)/config.json:/app/config.json \
  7dtd-discord-bridge
```

`config.json` is mounted in at runtime rather than baked into the image,
so it never ends up in an image layer, and you can edit it and just
`docker restart` without rebuilding.

## 7. Verify

```bash
docker logs 7dtd-discord-bridge
```
Look for `Discord client connected successfully.` and `Connected to
game.` with no errors. Test by chatting in-game and in Discord — messages
should relay both directions.

## Troubleshooting

- **Messages relaying twice** — almost always means two Dishorde
  containers are running at once (check `docker ps -a` and remove the
  extra one). Easy to end up with a duplicate if you rebuild/rerun
  without cleaning up the old container first.
- **`TOKEN_INVALID` errors in logs** — if you see a burst of these
  followed by a clean "Connected" line, that's usually just Docker's
  restart policy retrying from before you'd filled in a real token —
  only the most recent block of log lines matters.
- **Env var / config changes not applying** — remember `docker restart`
  re-reads `config.json` from disk (since it's mounted, not baked in),
  so a plain restart after editing it is enough — no rebuild needed.

## License

The `Dockerfile` and instructions in this repo are MIT — see
[LICENSE](LICENSE). Dishorde itself is a separate project with its own
license; see [LakeYS/Dishorde](https://github.com/LakeYS/Dishorde).
