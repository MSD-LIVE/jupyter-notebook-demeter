# BASE_TAG: 'latest' for main builds, 'dev' for dev builds (passed by the shared build workflow)
ARG BASE_TAG=latest
FROM ghcr.io/msd-live/jupyter/datascience-notebook:${BASE_TAG}

# Switch to root to install system packages or additional Python libraries
USER root

# Install required Python packages (already in the base image, so this is normally a no-op)
RUN pip install --no-cache-dir pandas numpy matplotlib seaborn

# Install the Demeter package from GitHub (unpinned: builds whatever is on its default branch)
RUN pip install git+https://github.com/JGCRI/demeter.git

# demeter 2.0.1 does `import pkg_resources`, which setuptools removed in version 82 (the 6.1.1 base ships 84).
# Keep setuptools below 82 until demeter stops using pkg_resources.
RUN pip install --no-cache-dir "setuptools<82"

# pandas<3: demeter writes into arrays taken from DataFrames (demeter_io/reader.py read_base), which are read-only
# under pandas 3 ("ValueError: assignment destination is read-only"). pandas 2.3 works with the base's numpy 2.
RUN pip install --no-cache-dir "pandas<3"

# TEMPORARY PATCH - should be fixed in demeter
# numpy>=2.1: demeter/change/expansion.py calls np.where() on a 0-d array, which now raises
# "ValueError: Calling nonzero on 0d arrays is not allowed". The old Dockerfile avoided this by pinning numpy 1.26.4,
# but the base's scipy, contourpy and pandas need numpy 2, so patch demeter instead. Fails the build if the line is not found
# (e.g. once demeter fixes it upstream, remove this step).
RUN f="$(python -c "import importlib.util as u; print(u.find_spec('demeter').submodule_search_locations[0])")/change/expansion.py" && \
    sed -i 's/np\.where(drawcells == 1)\[0\]/np.where(np.atleast_1d(drawcells == 1))[0]/' "$f" && \
    grep -q 'np.where(np.atleast_1d(drawcells == 1))' "$f"

# Copy notebook and example into the container
COPY notebooks /home/jovyan/notebooks

# Switch back to the regular user
# DO NOT switch to jovyan user or else the notebook won't be able to start as the correct user
# USER jovyan
