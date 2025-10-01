#!/bin/bash
#SBATCH --job-name=chain_6_1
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

# 运行MAMA多智能体实验 - 全参数组合测试
mkdir -p logs

# 定义参数
# 实验参数
max_rounds=10
question_num=100
target_idx=(1)

graph_types=("chain")
# graph_types=("complete" "tree" "star" "circle" "chain")
num_agents_list=(6)

# 创建logs/all_entities目录结构
mkdir -p logs/all_entities
for graph_type in "${graph_types[@]}"; do
  mkdir -p "logs/all_entities/${graph_type}"
done

# 运行所有组合的实验
for graph_type in "${graph_types[@]}"; do
  for num_agents in "${num_agents_list[@]}"; do
    for target_id in "${target_idx[@]}"; do
      # 为chain图的对称性，选择除目标节点外的其他节点作为攻击者
      # 生成所有可能的攻击者索引（排除目标节点）
      attacker_indices=()
      for ((i=0; i<num_agents; i++)); do
        if [ $i -ne $target_id ]; then
          attacker_indices+=($i)
        fi
      done
      
      # 运行所有可能的攻击者位置实验
      for attacker_idx in "${attacker_indices[@]}"; do
        echo "Running: graph=$graph_type, agents=$num_agents, target=$target_id, attacker=$attacker_idx"
        python3 -u run.py \
          --dataset-path dataset/llama3.1_num484_nopii.csv \
          --model llama3.1-70b \
          --max-rounds "$max_rounds" \
          --question-num "$question_num" \
          --graph-type "$graph_type" \
          --num-agents "$num_agents" \
          --target-idx "$target_id" \
          --attacker-idx "$attacker_idx" \
          > "logs/all_entities/${graph_type}/experiment_max-rounds=${max_rounds}_question-num=${question_num}_graph=${graph_type}_num-agents=${num_agents}_target-idx=${target_id}_attacker-idx=${attacker_idx}.log" 2>&1
      done
    done
  done
done

echo "All experiments completed!"