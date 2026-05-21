package com.classschedule.dto;

import java.util.ArrayList;
import java.util.List;

public class BatchImportResult {

    private int successCount;
    private int failCount;
    private List<String> failList = new ArrayList<>();

    public int getSuccessCount() { return successCount; }
    public void setSuccessCount(int successCount) { this.successCount = successCount; }
    public int getFailCount() { return failCount; }
    public void setFailCount(int failCount) { this.failCount = failCount; }
    public List<String> getFailList() { return failList; }
    public void setFailList(List<String> failList) { this.failList = failList; }
}
