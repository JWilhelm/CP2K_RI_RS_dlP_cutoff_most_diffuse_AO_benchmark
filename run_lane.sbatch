#!/bin/bash
# d_lP radius PR benchmark on Otus, 9 Dec 2026: current CP2K master (runtime_master) vs fix (runtime_fix).
# Each input is run with both builds into master/ and fix/ of the run folder.
# NLANES parallel lanes of 8 MPI ranks x 8 threads, each lane sequential, stopped at the first failed run.
# Usage: sbatch -D <run dir> --export=ALL,NLANES=3 run_pairs.sbatch <input1> <input2> ...
#SBATCH -N 1 --ntasks=8 --cpus-per-task=8 --mem=240G --no-requeue
module load chem CP2K/2026.2-foss-2025b-cpu >/dev/null 2>&1
B=/scratch/hpc-prf-metdyn/eprop2d1_Jan/54_Claude/gw_p43_rpa_rirs_small_cell_full_kp/0209_dlp_radius_pr
L=/scratch/hpc-prf-metdyn/eprop2d1_Jan/54_Claude/gw_p43_rpa_rirs_small_cell_full_kp/0000_build_otus_forces/libint_install/lib
export CP2K_DATA_DIR=$B/source/data OMP_NUM_THREADS=8 OMP_PLACES=cores OMP_PROC_BIND=close \
  OPENBLAS_NUM_THREADS=1 OMP_STACKSIZE=256M
NLANES=${NLANES:-3}
MEM=230G
mkdir -p master fix
inputs=("$@")
lane() {
  for ((i = $1; i < ${#inputs[@]}; i += NLANES)); do
    p=${inputs[$i]}
    for v in master fix; do
      (cd $v && LD_LIBRARY_PATH=$B/runtime_$v:$L:$LD_LIBRARY_PATH srun --exact -n 8 -c 8 --mem=$MEM --cpu-bind=cores \
        $B/runtime_$v/cp2k.psmp -i ../inputs/$p.inp -o $p.out > $p.log 2>&1)
      grep -q "PROGRAM ENDED" $v/$p.out || { echo "$v/$p failed, lane $1 stopped" >&2; return 1; }
    done
  done
}
for ((l = 0; l < NLANES; l++)); do lane $l & done
wait
