*** Settings ***
Library     SSHLibrary
Resource    api.resource

*** Variables ***
# Internal admin + LAN ingest exercise the admin path routes and the firewall
# rich rules. The HTTP check hits the PUBLIC viewer API, which the host route
# serves regardless of the admin allowlist.
${CONFIG}    {"web_host":"owncast.ci.test","lets_encrypt":false,"http2https":true,"ingest_reach":"lan","admin_access":"internal","admin_allowlist":["172.17.0.0/24"],"stream_key":"","admin_password":""}

*** Test Cases ***
Install the module
    IF    '${SCENARIO}' == 'update'
        ${output}  ${rc} =    Execute Command    add-module ${UPDATE_FROM} 1    return_rc=True
    ELSE
        ${output}  ${rc} =    Execute Command    add-module ${IMAGE_URL} 1    return_rc=True
    END
    Should Be Equal As Integers    ${rc}  0
    &{output} =    Evaluate    ${output}
    Set Global Variable    ${module_id}    ${output.module_id}

Configure the module
    Run task    module/${module_id}/configure-module    ${CONFIG}    decode_json=${FALSE}

The viewer API answers behind Traefik
    Wait Until Keyword Succeeds    60 times    10 seconds    Public config is served

Update to the image under test
    Skip If    '${SCENARIO}' != 'update'    scenario is ${SCENARIO}
    Run on node    api-cli run update-module --data '{"force":true,"module_url":"${IMAGE_URL}","instances":["${module_id}"]}'
    Wait Until Keyword Succeeds    60 times    10 seconds    Public config is served

Configuration reads back
    ${cfg} =    Run task    module/${module_id}/get-configuration    {}
    Should Be Equal    ${cfg['web_host']}    owncast.ci.test
    Should Be Equal    ${cfg['ingest_reach']}    lan
    Should Be Equal    ${cfg['admin_access']}    internal
    Should Be True    ${cfg['running']}

The RTMP ingest port is open on the node
    ${out} =    Run on node    ss -tlnH 'sport = :1935'
    Should Contain    ${out}    :1935    the RTMP ingest is not listening on 1935

Secrets are kept out of the module environment
    Secrets are kept out of the module environment    ${module_id}

*** Keywords ***
Public config is served
    ${out} =    Run on node    curl -fsSkL -H 'Host: owncast.ci.test' https://127.0.0.1/api/config
    Should Contain    ${out}    {    the public /api/config endpoint did not return JSON
