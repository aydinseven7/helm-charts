{{/*
Expand the name of the chart.
*/}}
{{- define "matterjs.name" -}}
{{- .Chart.Name }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "matterjs.fullname" -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create the chart label value (name-version).
*/}}
{{- define "matterjs.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels applied to every resource.
*/}}
{{- define "matterjs.labels" -}}
helm.sh/chart: {{ include "matterjs.chart" . }}
{{ include "matterjs.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Name of the ServiceAccount the pod runs as.
*/}}
{{- define "matterjs.serviceAccountName" -}}
{{- .Values.serviceAccount.name | default (include "matterjs.fullname" .) }}
{{- end }}

{{/*
Selector labels used in Deployment matchLabels and Service selector.
*/}}
{{- define "matterjs.selectorLabels" -}}
app.kubernetes.io/name: {{ include "matterjs.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: matter-server
{{- end }}

{{/*
Full image reference. image.tag defaults to appVersion; the chart's imageDigest
annotation belongs to appVersion, so it is only used when image.tag is empty.
*/}}
{{- define "matterjs.image" -}}
{{- $digest := .Values.image.digest -}}
{{- if and (not $digest) (not .Values.image.tag) -}}
{{- $digest = index (.Chart.Annotations | default dict) "imageDigest" -}}
{{- end -}}
{{- printf "%s:%s" .Values.image.repository (.Values.image.tag | default .Chart.AppVersion) -}}
{{- with $digest }}@{{ . }}{{ end -}}
{{- end }}
