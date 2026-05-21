package com.classschedule.dto;

public class ShareImportRequest {

    private String code;
    private Long semesterId;

    public String getCode() { return code; }
    public void setCode(String code) { this.code = code; }
    public Long getSemesterId() { return semesterId; }
    public void setSemesterId(Long semesterId) { this.semesterId = semesterId; }
}
