############################################################
### Dockerfile for Nanopore single cell ###
############################################################

# based on
FROM ontresearch/wf-single-cell:latest
# File Author / Maintainer and institution
LABEL maintainer="Ermin Zhao"
LABEL description="Nanopore single cell cDNA"

ENV DEBIAN_FRONTEND=noninteractive

# install dependencies
RUN apt-get update && apt-get install -y \
    awscli \
    python3-pip \
    git \
    gcc \
    g++ \
    zlib1g-dev \
    make \
    libz-dev \
    libxml2 \
    && rm -rf /var/lib/apt/lists/*


# Reset the DEBIAN_FRONTEND to dialog after the install
ENV DEBIAN_FRONTEND=dialog
