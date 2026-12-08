' Nova TV Premium: pregunta al servidor si este Roku esta enlazado y si tiene servicio.
sub init()
    m.top.functionName = "execute"
end sub

sub execute()
    cfg = Nova_Config()
    result = { ok: false, error: "Sin conexion" }
    secret = m.top.deviceId
    if secret = invalid or Len(secret) < 32
        result.error = "Falta el secreto del dispositivo"
        m.top.result = result
        return
    end if

    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.SetMessagePort(port)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    transfer.RetainBodyOnError(true)
    transfer.SetUrl(cfg.url + "/rest/v1/rpc/nova_device_hello")
    transfer.AddHeader("Content-Type", "application/json")
    transfer.AddHeader("Accept", "application/json")
    transfer.AddHeader("apikey", cfg.key)
    transfer.AddHeader("Authorization", "Bearer " + cfg.key)
    model = m.top.model
    if model = invalid then model = "Roku"
    body = FormatJson({ p_secret: secret, p_model: model })
    if not transfer.AsyncPostFromString(body)
        m.top.result = result
        return
    end if

    msg = wait(15000, port)
    if type(msg) = "roUrlEvent"
        code = msg.GetResponseCode()
        response = ParseJson(msg.GetString())
        if code = 200 and type(response) = "roAssociativeArray"
            result = response
            result.ok = true
        else
            result.error = "Respuesta del servidor (" + code.ToStr() + ")"
        end if
    else
        transfer.AsyncCancel()
        result.error = "Tiempo de espera agotado"
    end if
    m.top.result = result
end sub
