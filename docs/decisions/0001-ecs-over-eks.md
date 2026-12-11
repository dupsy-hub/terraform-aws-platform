# 0001. Use ECS on Fargate, not EKS, for the container module

- Status: accepted
- Date: 2026-12-11

## Context

The platform needs one module that runs containers. The two AWS options are
Amazon ECS and Amazon EKS. The project runs on a personal account with a
US$10 monthly budget, and every example must deploy in under 10 minutes so
it can be tested in CI and destroyed afterwards.

## Decision

Build an `ecs-service` module on AWS Fargate.

## Reasons

- **Cost.** An EKS control plane costs about US$0.10 an hour (about US$73 a
  month) before any worker runs. ECS has no control-plane charge, and
  Fargate bills only while tasks run.
- **Test speed.** An EKS cluster takes 10 to 15 minutes to create. An ECS
  service on Fargate is ready in a few minutes, which keeps Terratest runs
  short and cheap.
- **Scope.** Kubernetes is covered in depth by a separate project,
  `gitops-k8s-platform`. Repeating it here would add cost without adding
  new skills to show.

## Consequences

- The repo does not show EKS-specific work such as node groups or IRSA.
- The `vpc` module is still built to be EKS-ready (subnet tags for load
  balancers), so an EKS module could be added later without changes.
