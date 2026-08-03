# Run the Demo Without Installing Docker

You can run the entire project in **GitHub Codespaces**, using only a web
browser. The repository includes `.devcontainer/devcontainer.json`, which
creates a cloud development environment with Docker and Docker Compose.

## 1. Create the public GitHub repository

1. Sign in to GitHub.
2. Create a new public repository named:

   ```text
   cs6250-cdn-cache-bug-demo
   ```

3. Upload the full contents of this project. Make sure `.devcontainer/` is
   included.

## 2. Open the repository in Codespaces

1. Open the repository on GitHub.
2. Select **Code**.
3. Select the **Codespaces** tab.
4. Select **Create codespace on main**.
5. Wait until the browser-based VS Code environment opens.

The initial creation may take several minutes because Codespaces installs the
Docker-in-Docker feature.

## 3. Confirm Docker is available

In the Codespaces terminal, run:

```bash
docker --version
docker compose version
```

Both commands should print version information.

## 4. Run the demo

```bash
cd release-students/05-resilience
chmod +x scripts/demo.sh
docker compose down -v
./scripts/demo.sh
```

The script should finish with:

```text
DEMO COMPLETE: All assertions passed successfully!
```

## 5. Record the video

Record the browser window while showing:

1. The repository README.
2. The vulnerable and corrected NGINX configuration files.
3. The Codespaces terminal.
4. The complete `./scripts/demo.sh` output.
5. The final successful assertion message.

You do not need to open port 18080 in the browser because the automated script
tests the CDN internally from the Codespaces terminal. Codespaces can also
forward the application ports automatically if you want to inspect them.

## 6. Stop the environment after recording

Run:

```bash
docker compose down -v
```

Then stop or delete the codespace from the GitHub Codespaces page so it does not
continue consuming usage.
