# Variables
IMAGE_NAME      := recording-yoodle
IMAGE_VERSION   := latest
ECR_REPO_URI    := 637423208465.dkr.ecr.us-east-1.amazonaws.com/recording-yoodle
REGION          := us-east-1
STACK_NAME      := recorder-bot-stack
TEMPLATE_FILE   := template/YoodleRecordingCloudFormationTemplate.yaml
CONTAINER_NAME  := recorder-bot-container

SHELL := /bin/bash

all: build_upload deploy_infra

build_upload:
        @echo "Logging into Amazon ECR..."
        aws ecr get-login-password --region $(REGION) | docker login --username AWS --password-stdin $(ECR_REPO_URI)
        @echo "Building Docker image..."
        docker build -t $(IMAGE_NAME) .
        @echo "Tagging and pushing image..."
        docker tag $(IMAGE_NAME):latest $(ECR_REPO_URI):latest
        docker push $(ECR_REPO_URI):latest

run_local:
        @echo "Cleaning old containers..."
        docker stop $(CONTAINER_NAME) || true
        docker rm $(CONTAINER_NAME) || true
        @echo "Starting local test..."
        docker run \
                --rm \
                --privileged \
                --ipc=host \
                --network host \
                --cpus="2.0" \
                --memory="4g" \
                --device /dev/snd \
                --shm-size=2gb \
                -e MEETING_URL="https://yomiyoodle.ngrok.app/public/meeting?data=0a53121e1f071403021005181e1f3815534b53474842434249424440444315464840134012141040431010
535d531c141405181f163815534b4042434844465d5305141f101f053815534b5302021514530c" \
                --name $(CONTAINER_NAME) \
                $(IMAGE_NAME):latest

deploy_infra:
        @echo "Deploying CloudFormation recorder stack..."
        aws cloudformation deploy \
                --template-file $(TEMPLATE_FILE) \
                --stack-name $(STACK_NAME) \
                --region $(REGION) \
                --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM \
                --parameter-overrides ImageUri=$(ECR_REPO_URI):latest

logs:
        aws logs tail /ecs/recorder-bot --follow --region $(REGION)

.PHONY: all build_upload run_local deploy_infra logs