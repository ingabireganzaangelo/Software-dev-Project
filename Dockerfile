FROM gcc:14.2 AS build

# Create the folder /app and work inside it.
WORKDIR /app
COPY Capacitance.c .

# Compile the code into a program called Capacitance.
RUN gcc -static -o Capacitance Capacitance.c -lm

FROM scratch
ARG VERSION=1.0
LABEL version="${VERSION}"
COPY --from=build /app/Capacitance /Capacitance

# Run as a non-root user (65534 = "nobody")
USER 65534:65534

# When the container starts, run /Capacitance. 
# Any arguments you pass to docker run like 2 10 are handed to it.
ENTRYPOINT ["/Capacitance"]
