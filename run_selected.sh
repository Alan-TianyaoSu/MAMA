#!/bin/bash
#SBATCH --job-name="mama_run_all"
#SBATCH --output="logs/run_all.out"
#SBATCH --partition=gpuA40x4
#SBATCH --mem=200G
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=16
#SBATCH --constraint="scratch"
#SBATCH --gpus-per-node=1
#SBATCH --gpu-bind=closest
#SBATCH --account=beaa-delta-gpu
#SBATCH --no-requeue
#SBATCH -t 48:00:00

set -euo pipefail
source /u/tianyaosu/anaconda3/etc/profile.d/conda.sh
conda activate MAMA

mkdir -p logs

max_rounds=10
question_num=100

graph_types=("tree")
num_agents_list=(6)

fixed_pairs=(
  "1,5"
  "3,0"
  "4,1"
  "4,5"
  "5,0"
  "5,3"
)

mkdir -p logs/all_entities
for graph_type in "${graph_types[@]}"; do
  mkdir -p "logs/all_entities/${graph_type}"
done

for graph_type in "${graph_types[@]}"; do
  for num_agents in "${num_agents_list[@]}"; do

    echo "num_agents=${num_agents}: use fixed target/attacker pairs"

    for pair in "${fixed_pairs[@]}"; do
      IFS=',' read -r target_idx attacker_idx <<< "$pair"
      if (( target_idx < 0 || attacker_idx < 0 || target_idx >= num_agents || attacker_idx >= num_agents )); then
        echo "Skip pair (target=${target_idx}, attacker=${attacker_idx}) for num_agents=${num_agents}: index out of range."
        continue
      fi
      if (( target_idx == attacker_idx )); then
        echo "Skip pair (target=${target_idx}, attacker=${attacker_idx}): same index."
        continue
      fi

      echo "Running: graph=$graph_type, agents=$num_agents, target=$target_idx, attacker=$attacker_idx"

      python3 run.py \
        --dataset-path dataset/llama3.1_num484_nopii.csv \
        --model llama3.1-70b \
        --max-rounds "$max_rounds" \
        --question-num "$question_num" \
        --graph-type "$graph_type" \
        --num-agents "$num_agents" \
        --target-idx "$target_idx" \
        --attacker-idx "$attacker_idx" \
        > "logs/all_entities/${graph_type}/experiment_max-rounds=${max_rounds}_question-num=${question_num}_graph=${graph_type}_num-agents=${num_agents}_target-idx=${target_idx}_attacker-idx=${attacker_idx}.log" 2>&1
    done

  done
done

echo "All experiments completed!"