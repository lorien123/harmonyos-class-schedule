package com.classschedule.dto;

import java.time.LocalDateTime;

public class ShareResult {

    private String shareCode;
    private LocalDateTime expireTime;

    public String getShareCode() { return shareCode; }
    public void setShareCode(String shareCode) { this.shareCode = shareCode; }
    public LocalDateTime getExpireTime() { return expireTime; }
    public void setExpireTime(LocalDateTime expireTime) { this.expireTime = expireTime; }
}
