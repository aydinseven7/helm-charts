{{/*
Expand the name of the chart.
*/}}
{{- define "upsnap.name" -}}
{{- .Chart.Name }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "upsnap.fullname" -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create the chart label value (name-version).
*/}}
{{- define "upsnap.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels applied to every resource.
*/}}
{{- define "upsnap.labels" -}}
helm.sh/chart: {{ include "upsnap.chart" . }}
{{ include "upsnap.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
ServiceAccount name: serviceAccount.name, or the release name.
*/}}
{{- define "upsnap.serviceAccountName" -}}
{{- .Values.serviceAccount.name | default (include "upsnap.fullname" .) }}
{{- end }}

{{/*
Selector labels used in Deployment matchLabels and Service selector.
*/}}
{{- define "upsnap.selectorLabels" -}}
app.kubernetes.io/name: {{ include "upsnap.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Image tag: uses .Values.image.tag when set, otherwise falls back to the
chart's appVersion (Chart.yaml).
*/}}
{{- define "upsnap.imageTag" -}}
{{- .Values.image.tag | default .Chart.AppVersion -}}
{{- end }}

{{/*
Full image reference. The chart's imageDigest annotation belongs to appVersion,
so it is only used when image.tag is empty.
*/}}
{{- define "upsnap.image" -}}
{{- $digest := .Values.image.digest -}}
{{- if and (not $digest) (not .Values.image.tag) -}}
{{- $digest = index (.Chart.Annotations | default dict) "imageDigest" -}}
{{- end -}}
{{- printf "%s:%s" .Values.image.repository (include "upsnap.imageTag" .) -}}
{{- with $digest }}@{{ . }}{{ end -}}
{{- end }}
