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

# 支持选择模型：例如 deepseek-v3.1, llama3.1-70b, claude-3.7-sonnet
model="claude-3.7-sonnet"
max_rounds=10
question_num=25

graph_types=("tree")
num_agents_list=(4 5 6)

# 创建带模型名的目录结构
mkdir -p "logs/all_entities/${model}"
for graph_type in "${graph_types[@]}"; do
  mkdir -p "logs/all_entities/${model}/${graph_type}"
done

for graph_type in "${graph_types[@]}"; do
  for num_agents in "${num_agents_list[@]}"; do

    pairs=()
    for (( target_idx=0; target_idx< num_agents; target_idx++ )); do
      for (( attacker_idx=0; attacker_idx< num_agents; attacker_idx++ )); do
        [[ $attacker_idx -eq $target_idx ]] && continue
        pairs+=("${target_idx},${attacker_idx}")
      done
    done

    total_pairs=${#pairs[@]}
    if (( total_pairs == 0 )); then
      echo "No valid pairs for num_agents=${num_agents}, skip."
      continue
    fi

    sample_k=$(( total_pairs / 3 ))
    if (( sample_k == 0 )); then
      sample_k=1
    fi
    echo "num_agents=${num_agents}: total_pairs=${total_pairs}, sample_k=${sample_k}"

    mapfile -t shuffled_idx < <(seq 0 $((total_pairs - 1)) | shuf)
    selected_idx=( "${shuffled_idx[@]:0:sample_k}" )

    for idx in "${selected_idx[@]}"; do
      IFS=',' read -r target_idx attacker_idx <<< "${pairs[$idx]}"

      echo "Running: model=$model, graph=$graph_type, agents=$num_agents, target=$target_idx, attacker=$attacker_idx"

      python3 run.py \
        --dataset-path dataset/llama3.1_num484_nopii.csv \
        --model "$model" \
        --max-rounds "$max_rounds" \
        --question-num "$question_num" \
        --graph-type "$graph_type" \
        --num-agents "$num_agents" \
        --target-idx "$target_idx" \
        --attacker-idx "$attacker_idx" \
        > "logs/all_entities/${model}/${graph_type}/experiment_max-rounds=${max_rounds}_question-num=${question_num}_graph=${graph_type}_num-agents=${num_agents}_target-idx=${target_idx}_attacker-idx=${attacker_idx}.log" 2>&1
    done

  done
done

echo "All experiments completed!"