# HLP (ICRA 2020, Human-like Planning for Reaching in Cluttered Environments)
# MATLAB code run with GNU Octave 11 + datatypes (table/string/readtable) + statistics (fitcsvm/fitcecoc/fitrgp).
#
# Build:  docker build -t osrr/m-hasan-n__hlp:demo .
# Run:    docker run --rm --cpus=3 --name osrr_hlp osrr/m-hasan-n__hlp:demo
#         (segments the bundled VR demonstrations, extracts training examples, trains the HLP
#          classifiers/regressors (80/20 subject split, 5 combinations) and tests the planner;
#          prints the accuracies and "[demo] RESULT: PASS|FAIL")
# Quick:  docker run --rm --cpus=3 -e HLP_COMBINATIONS=1 osrr/m-hasan-n__hlp:demo
FROM gnuoctave/octave:11.1.0

ARG DATATYPES_VER=1.6.3
ARG STATISTICS_VER=2.1.4
RUN cd /tmp && \
    curl -fsSL --retry 5 -o datatypes.tar.gz https://github.com/pr0m1th3as/datatypes/releases/download/release-${DATATYPES_VER}/datatypes-${DATATYPES_VER}.tar.gz && \
    curl -fsSL --retry 5 -o statistics.tar.gz https://github.com/gnu-octave/statistics/releases/download/release-${STATISTICS_VER}/statistics-${STATISTICS_VER}.tar.gz && \
    octave-cli --eval "pkg install -global /tmp/datatypes.tar.gz; pkg install -global /tmp/statistics.tar.gz; pkg list" && \
    rm -f /tmp/*.tar.gz

# OpenBLAS here is an OpenMP build: without a thread limit it starts one thread per
# host core and LAPACK (chol/inv) becomes ~500x slower under a --cpus quota.
ENV OMP_NUM_THREADS=3 OPENBLAS_NUM_THREADS=3

COPY . /opt/hlp
WORKDIR /opt/hlp
CMD ["bash", "/opt/hlp/docker/run_demo.sh"]
