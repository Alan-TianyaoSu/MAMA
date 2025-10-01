#!/bin/bash
#SBATCH --job-name=mama_run_complete
#SBATCH --partition=cpu
#SBATCH --account=beaa-delta-cpu        
#SBATCH --mem=64G
#SBATCH --ntasks=1
#SBATCH --nodes=1
#SBATCH --cpus-per-task=8
#SBATCH --time=24:00:00
#SBATCH --output="logs/out/%x/%j.out"
#SBATCH --chdir=/projects/beaa/jliu55/MAMA
#SBATCH --mail-user=1501985905@qq.com
#SBATCH --mail-type=BEGIN,END,FAIL

# 激活conda环境
source /u/jliu55/miniconda3/etc/profile.d/conda.sh
conda activate mama

# 运行MAMA多智能体实验 - 全参数组合测试
mkdir -p logs

# 定义参数
# 实验参数
max_rounds=10
question_num=100
target_idx=0

graph_types=("complete")
# graph_types=("complete" "tree" "star" "circle" "chain")
num_agents_list=(6)
# num_agents_list=(4 5 6)

# 创建logs/all_entities目录结构
mkdir -p logs/all_entities
for graph_type in "${graph_types[@]}"; do
  mkdir -p "logs/all_entities/${graph_type}"
done

# 运行所有组合的实验
for graph_type in "${graph_types[@]}"; do
  for num_agents in "${num_agents_list[@]}"; do
    # 计算attacker-idx的连续序列，从1开始到(num_agents / 2)截止
    for attacker_idx in $(seq 1 $((num_agents / 2))); do
      echo "Running: graph=$graph_type, agents=$num_agents, attacker=$attacker_idx"
      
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