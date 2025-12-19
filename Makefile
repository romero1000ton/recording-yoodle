# Deploy and build from bot image to ECR
IMAGE_NAME=recording-yoodle
IMAGE_VERSION=latest
ENV_FILE=container.env
CONTAINER_NAME=recorder-bot-container
IMAGE_LABEL=$(IMAGE_NAME):$(IMAGE_VERSION)

# ECR/ECS variables
REGION = $(word 4, $(subst ., , $(ECR_REPO_URI)))
REPO_NAME = $(lastword $(subst /, , $(ECR_REPO_URI)))
CLUSTER_NAME = recorder-bot-cluster
TASK_FAMILY = recorder-bot-task
ECR_REPO_URI = 637423208465.dkr.ecr.us-east-1.amazonaws.com/recording-yoodle
SHELL := /bin/bash

# Main task build + push + register_task
all: build_upload register_task

build_upload:
        @REGEX='^[0-9]{12}\.dkr\.ecr\..+\.amazonaws\.com\/[a-z0-9_/-]+$$'; \
        if [[ $(ECR_REPO_URI) =~ $$REGEX ]]; then \
                echo "Valid ECR URI format"; else \
                echo "Invalid ECR URI format"; \
                exit 1; \
        fi

        aws ecr get-login-password --region $(REGION) | docker login --username AWS --password-stdin $(ECR_REPO_URI)
        docker build -t $(REPO_NAME) .
        docker tag $(REPO_NAME):latest $(ECR_REPO_URI):latest
        docker push $(ECR_REPO_URI):latest
        @echo Image URI in ECR repository: $(ECR_REPO_URI):latest

# Build local image
image:
        docker image build -t $(IMAGE_LABEL) .

# Run local container to test
run:
        docker run \
                --rm \
                --env-file $(ENV_FILE) \
                --name $(CONTAINER_NAME) \
                $(IMAGE_LABEL) 2>&1 | tee $(CONTAINER_NAME).log

# Create ECS cluster (only once)
create_cluster:
        aws ecs create-cluster --cluster-name $(CLUSTER_NAME) --region $(REGION) || true

# Register task definition in ECS
register_task:
        aws ecs register-task-definition \
                --cli-input-json file://task_definition.json \
                --region $(REGION)

.PHONY: all build_upload image run create_cluster register_task