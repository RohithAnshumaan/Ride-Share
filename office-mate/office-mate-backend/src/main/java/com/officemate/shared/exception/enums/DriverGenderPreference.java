package com.officemate.shared.enums;

/**
 * Enum representing driver gender preferences for ride matching.
 * Used to ensure driver comfort and safety preferences are respected.
 */
public enum DriverGenderPreference {
    /**
     * Driver prefers rides with female riders only
     */
    FEMALE_RIDERS_ONLY,
    
    /**
     * Driver (male) prefers maximum one female rider per ride
     */
    ONE_FEMALE_MAXIMUM,
    
    /**
     * Driver has no gender preference for ride matching
     */
    NO_PREFERENCE
}