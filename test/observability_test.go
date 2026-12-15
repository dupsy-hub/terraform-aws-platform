package test

import (
	"context"
	"testing"

	awssdk "github.com/aws/aws-sdk-go-v2/aws"
	"github.com/aws/aws-sdk-go-v2/service/cloudwatchlogs"
	"github.com/gruntwork-io/terratest/modules/aws"
	"github.com/gruntwork-io/terratest/modules/terraform"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestObservability checks that each log group exists, is encrypted with the
// module's own KMS key and keeps logs for the requested number of days.
func TestObservability(t *testing.T) {
	t.Parallel()

	opts := exampleOptions(t, "observability", uniqueName())

	defer terraform.Destroy(t, opts)
	terraform.InitAndApply(t, opts)

	keyArn := terraform.Output(t, opts, "kms_key_arn")
	groups := terraform.OutputMap(t, opts, "log_group_names")
	assert.NotEmpty(t, terraform.Output(t, opts, "alarm_topic_arn"))

	// Retention the example asks for, per log group.
	wantRetention := map[string]int32{"app": 7, "audit": 30}
	require.Len(t, groups, len(wantRetention))

	logs := aws.NewCloudWatchLogsClient(t, region)

	for key, name := range groups {
		out, err := logs.DescribeLogGroups(context.Background(), &cloudwatchlogs.DescribeLogGroupsInput{
			LogGroupNamePrefix: awssdk.String(name),
		})
		require.NoError(t, err)
		require.Len(t, out.LogGroups, 1, "log group %s should exist", name)

		group := out.LogGroups[0]
		assert.Equal(t, keyArn, awssdk.ToString(group.KmsKeyId), "log group %s should use the module's KMS key", name)
		assert.Equal(t, wantRetention[key], awssdk.ToInt32(group.RetentionInDays), "retention of log group %s", name)
	}
}
