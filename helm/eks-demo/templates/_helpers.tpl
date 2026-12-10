{{- define "eks-demo.name" -}}{{ .Chart.Name }}{{- end }}
{{- define "eks-demo.fullname" -}}{{ .Release.Name }}{{- end }}
{{- define "eks-demo.labels" -}}
app.kubernetes.io/name: {{ include "eks-demo.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}
