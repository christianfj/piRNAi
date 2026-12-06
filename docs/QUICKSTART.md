# Quick start: run piRNAi on your own computer

This page is for biologists. You do not need to know R or programming. You type **one command**, once; after that, you start the
app with a mouse click. Everything runs on your own computer: your gene names and sequences are not sent anywhere, and nothing
depends on a web server that someone has to keep running.

**You need:** a Windows, Mac or Linux computer with at least 8 GB of memory and about 6 GB of free disk space, an internet
connection for the first download (about 600 MB; afterwards the app works without internet), and the free program **Docker Desktop** (step 1).

## 1. Install Docker Desktop (once)

Docker Desktop is a program that runs ready-made "boxes" containing software, so that you do not have to install R and
other tools yourself. piRNAi is delivered as such a box (called an *image*), with its database inside.

1. Go to <https://www.docker.com/products/docker-desktop/> and download the installer for your computer.
   * **Mac:** choose the version for your chip. Click the Apple menu, then *About This Mac*. If it says **Apple M1, M2, M3 or M4**,
     choose *Apple Silicon*. If it says **Intel**, choose *Intel chip*.
   * **Windows:** choose *Windows*. The installer may ask to turn on "WSL 2" or "virtualization" and to restart the computer;
     accept. (If Docker says that virtualization is switched off in the BIOS, ask your IT support.)
2. Install it like any other program, then **open Docker Desktop** and wait until it says that the engine is running (a green
   "Engine running" at the bottom left). You can skip signing in or creating an account if it lets you.
3. Leave Docker Desktop open (it can be minimized) whenever you use piRNAi.

Docker Desktop is free for personal use, education and small companies; check Docker's terms for your institution. Other programs
that run images (for example Podman Desktop or Rancher Desktop) also work, but these instructions assume Docker Desktop.

## 2. Start piRNAi (the first time)

1. Open a **terminal**: on a Mac, press Command + Space, type `Terminal` and press Enter. On Windows, click Start, type
   `PowerShell` and press Enter. On Linux, open your terminal program. A window with a blinking cursor opens.
2. Copy this whole line, paste it into the terminal window and press Enter:

```
docker run -d --name pirnai -p 3838:3838 ghcr.io/christianfj/pirnai:latest
```

3. **The first time**, the computer downloads the app and its database (about 600 MB, a few minutes). The terminal then prints a
   long line of letters and digits, and the cursor comes back. That is all: the app is now running in the background.
4. Open your web browser (Chrome, Firefox, Safari or Edge) and go to **<http://localhost:3838>**. After a few seconds you should see
   the piRNAi page.

## 3. Use it

On the **Designer** tab, **Simple**: type a gene name, a WormBase ID or a transcript name, click **Search**, choose the isoform and the
options, and click **Generate piRNAi cluster**. The six synthetic guide piRNAs appear in a table, with the sequence of the transgene
below, and a button saves the **annotated GenBank file** (it opens in ApE, Benchling and similar programs). **Advanced** lets you type
your own 20-mers, search the database, or use the ready-made sg-piRNAs for common fluorophores. The **Downloads** tab has the
guide-piRNA tracks and the annotated fluorophore sequences. The design is described in the paper: Priyadarshini *et al.* (2022),
Nature Methods 19:187-194, [doi:10.1038/s41592-021-01369-z](https://doi.org/10.1038/s41592-021-01369-z).
Please check a design before you order synthesis.

## 4. Stop it and start it again

You do not need the terminal after the first time.

* **Open Docker Desktop**, click **Containers** on the left. You will see `pirnai`. Click the **square (stop)** button to stop it,
  and the **triangle (start)** button to start it again. After starting, wait about 10 seconds and reload the page in your browser.
  (After you restart the computer, you start it the same way.)
* Docker Desktop must be open for the app to work.
* To see messages from the app (useful when something goes wrong), click the container's name, then the **Logs** tab.

## 5. Check that your copy gives the correct results (optional)

The image contains the results that the original, unmodified app gave for 375 fixed inputs. This command repeats them and compares
(about a minute):

```
docker exec pirnai pirnai-check
```

It should print `OK: all 375 reference cases give exactly the expected results.`

## 6. Get a newer version, or the exact version of a publication

```
docker rm -f pirnai
docker pull ghcr.io/christianfj/pirnai:latest
docker run -d --name pirnai -p 3838:3838 ghcr.io/christianfj/pirnai:latest
```

For a design that must be reproducible exactly, use a fixed version instead of `latest`, for example `ghcr.io/christianfj/pirnai:v1.0.0`.
Every version is archived on Zenodo with a saved copy of the image (see the DOI in the README), so it can be loaded years later with
`docker load -i <file>.tar.gz` even if the download site is gone.

## If something goes wrong

| What you see | What to do |
|---|---|
| `Cannot connect to the Docker daemon`, `docker: command not found`, or "is the docker daemon running?" | Docker Desktop is not open yet. Open it and wait for "Engine running", then try again. |
| `port is already allocated` or `address already in use` | Another program uses port 3838. Use another number for the first one, for example `-p 8080:3838`, and open `http://localhost:8080` instead. |
| `The container name "/pirnai" is already in use` | It is already installed. Start it in Docker Desktop (Containers, triangle button), or remove it with `docker rm -f pirnai` and run the command again. |
| The page does not open | Wait 20 seconds and reload. In Docker Desktop, check that the container is *Running*, and look at its **Logs** for the line `Listening on http://0.0.0.0:3838`. |
| The download of the app fails at your institution | The network may block the download site (`ghcr.io`). Download the saved copy of the image from the Zenodo page instead and load it with `docker load`. |
| On Windows: a message about WSL or virtualization | Follow Docker Desktop's instructions, restart the computer, and open Docker Desktop again. |

## Other ways to run it

* **Without Docker, from R:** see the README (section "Run it yourself").
* **To cite:** the paper (see the README); the software DOI is in the README and in `CITATION.cff`.
