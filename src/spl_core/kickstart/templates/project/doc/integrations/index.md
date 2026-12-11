# Integrations

{% if not build_config.integrations_info %}
This variant has no integrations.
{% elif build_config.target == 'reports' %}
```{toctree}
:maxdepth: 2

{% for integration_info in build_config.integrations_info %}
{% if integration_info.has_docs %}
/{{ build_config.reports_output_dir }}/{{ integration_info.name }}_index
{% endif %}
{% endfor %}
```
{% else %}
```{toctree}
:maxdepth: 2

{% for integration_info in build_config.integrations_info %}
{% if integration_info.has_docs %}
{{ integration_info.long_name or integration_info.name }} </{{ integration_info.path }}/doc/index>
{% endif %}
{% endfor %}
```
{% endif %}
