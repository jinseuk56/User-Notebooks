#!/usr/bin/env bash
# Submits one cluster job that calibrates every gold cross-grating scan in a folder.
#
#   bash submit_au_calibration.sh <gold folder> [--save-folder FOLDER] [--overwrite]
#
# Example:
#   bash submit_au_calibration.sh /dls/e02/data/2025/mgXXXXX-X/processing/Merlin/au_xgrating
#
# The job script and its log are written to <gold folder>/cluster_logs. Calibration files and check
# figures go next to the data of each scan, unless a save folder is given.
set -euo pipefail

# Settings of the ePSIC cluster, the same as in Load_change_submit_array_calibration.ipynb
PARTITION=${PARTITION:-cs04r}
TIME=${TIME:-02:00:00}
MEM=${MEM:-0G}                    # 0G: all memory of the node
SETUP=${SETUP:-module load python/epsic3.10}
SSH_HOST=${SSH_HOST:-wilson}      # used only if sbatch is not available on this machine

if [ $# -lt 1 ] || [ ! -d "$1" ]; then
    echo "usage: bash submit_au_calibration.sh <gold folder> [--save-folder FOLDER] [--overwrite]" >&2
    exit 1
fi
code=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/au_calibration.py
gold=$(cd "$1" && pwd)
shift
logs=$gold/cluster_logs
mkdir -p "$logs"
job=$logs/au_calibration_$(date +%Y%m%d_%H%M%S).sh

cat > "$job" <<END
#!/usr/bin/env bash
#SBATCH --partition=$PARTITION
#SBATCH --job-name=au_calibration
#SBATCH --time=$TIME
#SBATCH --nodes=1
#SBATCH --tasks-per-node=1
#SBATCH --mem=$MEM
#SBATCH --chdir="$PWD"
#SBATCH --output="${job%.sh}_%j.out"

$SETUP
python $(printf '%q ' "$code" "$gold" "$@")
END

echo "job script: $job"
if command -v sbatch > /dev/null; then
    sbatch "$job"
else
    printf 'sbatch %q\nlogout\n' "$job" | ssh -tt "$SSH_HOST"
fi
