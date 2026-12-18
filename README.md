# RC Charge Calculator

This is a small project I built for my software dev course. It works out how a capacitor charges through a resistor. The actual maths is done by a short C program, and I wrapped it in Docker so it runs the same way everywhere. On top of that there's a simple web page, and I also set it up to run as a Job and a CronJob on Kubernetes.

You give it a resistance (ohms), a capacitance (µF) and a supply voltage (V). It tells you the time constant, how long until the capacitor is basically full, the maximum charge and the starting current. It also prints a small table for the first 5 time constants, and you can ask for the voltage, current and charge at any specific time you like.

The formulas it uses:

- time constant: tau = R × C
- voltage at time t: Vc = V × (1 − e^(−t/tau))
- current at time t: I = (V / R) × e^(−t/tau)
- charge at time t: Q = C × V × (1 − e^(−t/tau))

## What's in here

- `Capacitance.c` - the calculator itself
- `Dockerfile` - builds the image (`capacitance:1.0`)
- `server.py` - small Python web server for the web page
- `index.html` - the web page
- `Job.yaml` - Kubernetes Job, runs one calculation
- `CronJob.yaml` - Kubernetes CronJob, runs a calculation every 10 minutes
- `test.sh` - tests for the C program (through Docker)
- `test-web.sh` - tests for the web server

## What you need

- Docker
- Python 3 for the web server (nothing to pip install, it only uses the standard library)
- minikube and kubectl, but only if you want to try the Kubernetes files

## Build the image

```sh
docker build -t capacitance:1.0 .
```

The Dockerfile is a two-stage build. GCC compiles the C file into a static binary, then only that binary is copied into an empty `scratch` image. That keeps the final image tiny, and it runs as a normal user (`nobody`) instead of root.

## Run it from the command line

Pass R, C and V, and then any times (in seconds) you want to check:

```sh
docker run --rm capacitance:1.0 1000 100 9 0.05 0.3
```

With R = 1000 ohms, C = 100 µF and V = 9 V you get a time constant of 0.1 s, a max charge of 0.0009 C and a starting current of 0.009 A. At 0.05 s the capacitor is at about 3.54 V, and at 0.3 s it's at about 8.55 V.

If you leave out the arguments it switches to interactive mode and asks you for the values one at a time. After the table it lets you keep typing times until you enter a negative number.

```sh
docker run -it --rm capacitance:1.0
```

R and C have to be bigger than zero, and times can't be negative. If you give it just one or two numbers it prints a usage message and quits.

## Run the web page

Make sure the image is built first, because the server starts a container for every calculation.

```sh
python3 server.py
```

Then open http://localhost:8000, fill in the boxes and press Calculate. For the times box you can separate the numbers with spaces or commas, and it's optional.

A few things worth knowing:

- The server has to be able to talk to Docker, so Docker needs to be running on the same machine.
- It listens on `localhost` by default. You can change that with the `HOST` environment variable.
- A calculation times out after 20 seconds.
- There's also `/metrics`, which shows how many calculations worked or failed and how long they took, in Prometheus format. I added this so it could be monitored.

## Kubernetes

I used minikube. Load the image in first, since the YAML files use the local copy and don't pull it from a registry:

```sh
minikube start
minikube image load capacitance:1.0
kubectl apply -f Job.yaml
kubectl logs job/capacitance-job
```

The Job runs once with the same example numbers as above and then stops (no retries if it fails). The container is limited to 64Mi of memory and a quarter of a CPU core.

`CronJob.yaml` does the same calculation every 10 minutes and keeps the last 3 successful runs and 1 failed run:

```sh
kubectl apply -f CronJob.yaml
kubectl get cronjobs
```

## Tests

For the C program:

```sh
sh test.sh
```

By default it tests `capacitance:1.0`, but you can pass a different image name as the first argument.

For the website, start `server.py` in one terminal and run this in another:

```sh
sh test-web.sh
```

Both scripts print PASS or FAIL for each check and finish with a summary. They check the normal results and also that bad input (letters, zero, negative numbers, missing arguments) gets rejected.

## Things I'd still like to do

- Run the calculation without launching a new container for every web request, because it's a bit slow
- Add a graph of the charging curve to the web page
- Put the CI workflows back (they were in the repo at one point but aren't in this version)
