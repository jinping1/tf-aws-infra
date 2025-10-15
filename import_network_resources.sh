#!/bin/bash
# =============================================
# Terraform Import Script for AWS Network Setup
# ---------------------------------------------
# 说明:
# 将你 AWS 已有的 VPC、子网、IGW、路由表等资源
# 导入回 Terraform 状态 (terraform.tfstate)
# =============================================

# ⚙️ Step 1. 修改为你的真实资源 ID（从 AWS 控制台复制）
VPC_ID="vpc-0595d73c0fd0807c8"
IGW_ID="igw-0dd6ded452a1fbdce"
PUBLIC_RT_ID="rtb-00784d12fa1166c0f"
PRIVATE_RT_ID="rtb-0ad8da716dc308e3d"

# 公网子网
PUBLIC_SUBNET_1="subnet-0632814821fcc786f"
PUBLIC_SUBNET_2="subnet-05e127eda4ccae88c"
PUBLIC_SUBNET_3="subnet-0e0fca58069db149c"

# 私网子网
PRIVATE_SUBNET_1="subnet-09eb06a9bab387a25"
PRIVATE_SUBNET_2="subnet-0dc593cf2f33e1f8c"
PRIVATE_SUBNET_3="subnet-03107a9a85be74e32"

# =============================================
# ⚙️ Step 2. 开始导入
# =============================================

echo "=== Importing VPC ==="
terraform import -state=terraform.demo.tfstate aws_vpc.main $VPC_ID

echo "=== Importing Internet Gateway ==="
terraform import -state=terraform.demo.tfstate aws_internet_gateway.main $IGW_ID

echo "=== Importing Public Subnets ==="
terraform import -state=terraform.demo.tfstate aws_subnet.public[0] $PUBLIC_SUBNET_1
terraform import -state=terraform.demo.tfstate aws_subnet.public[1] $PUBLIC_SUBNET_2
terraform import -state=terraform.demo.tfstate aws_subnet.public[2] $PUBLIC_SUBNET_3

echo "=== Importing Private Subnets ==="
terraform import -state=terraform.demo.tfstate aws_subnet.private[0] $PRIVATE_SUBNET_1
terraform import -state=terraform.demo.tfstate aws_subnet.private[1] $PRIVATE_SUBNET_2
terraform import -state=terraform.demo.tfstate aws_subnet.private[2] $PRIVATE_SUBNET_3

echo "=== Importing Route Tables ==="
terraform import -state=terraform.demo.tfstate aws_route_table.public $PUBLIC_RT_ID
terraform import -state=terraform.demo.tfstate aws_route_table.private $PRIVATE_RT_ID

echo "=== Importing Route Table Associations ==="
# ⚠️ 注意: 这里假设 public_x 对应 PUBLIC_SUBNET_x，依次类推
terraform import -state=terraform.demo.tfstate aws_route_table_association.public_1 ${PUBLIC_SUBNET_1}/${PUBLIC_RT_ID}
terraform import -state=terraform.demo.tfstate aws_route_table_association.public_2 ${PUBLIC_SUBNET_2}/${PUBLIC_RT_ID}
terraform import -state=terraform.demo.tfstate aws_route_table_association.public_3 ${PUBLIC_SUBNET_3}/${PUBLIC_RT_ID}

terraform import -state=terraform.demo.tfstate aws_route_table_association.private_1 ${PRIVATE_SUBNET_1}/${PRIVATE_RT_ID}
terraform import -state=terraform.demo.tfstate aws_route_table_association.private_2 ${PRIVATE_SUBNET_2}/${PRIVATE_RT_ID}
terraform import -state=terraform.demo.tfstate aws_route_table_association.private_3 ${PRIVATE_SUBNET_3}/${PRIVATE_RT_ID}

echo "✅ All demo environment imports completed successfully!"
