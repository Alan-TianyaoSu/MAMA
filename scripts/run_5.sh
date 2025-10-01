#!/bin/bash
#SBATCH --job-name=mama_run_selected
#SBATCH --partition=gpuA40x4
#SBATCH --mem=64G
#SBATCH --nodes=1
#SBATCH --ntasks-per-node=1
#SBATCH --cpus-per-task=16
#SBATCH --constraint="scratch"
#SBATCH --gpus-per-node=1
#SBATCH --gpu-bind=closest
#SBATCH --account=beaa-delta-gpu
#SBATCH --no-requeue
#SBATCH --time=48:00:00
#SBATCH --output="logs/out/%x/%j.out"
#SBATCH --chdir=/projects/beaa/jliu55/MAMA
#SBATCH --mail-user=1501985905@qq.com
#SBATCH --mail-type=BEGIN,END,FAIL

# 激活conda环境
source /u/jliu55/miniconda3/etc/profile.d/conda.sh
conda activate mama

mkdir -p logs
mkdir -p logs/all_entities

max_rounds=10
question_num=100
graph_types=("tree")
num_agents=5   

declare -a selected_pairs=(
  "2,3"
  "2,4"
  "3,0"
  "3,2"
  "4,2"
)

for graph_type in "${graph_types[@]}"; do
  mkdir -p "logs/all_entities/${graph_type}"
done

for graph_type in "${graph_types[@]}"; do
  for pair in "${selected_pairs[@]}"; do
    IFS=',' read -r target_idx attacker_idx <<< "$pair"
    echo "Running: graph=$graph_type, agents=$num_agents, target=$target_idx, attacker=$attacker_idx"

    python3 -u run.py \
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

echo "Selected experiments completed!"